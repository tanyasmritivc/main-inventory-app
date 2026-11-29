"""Reviewed supplier documents. Quantities in purchase records are never stock."""

import csv
import json
import os
import subprocess
import sys
import hashlib
import zipfile
from pathlib import Path, PurePosixPath
from typing import Literal
from uuid import UUID

from fastapi import HTTPException
from postgrest.exceptions import APIError
from pydantic import BaseModel, ConfigDict, Field, ValidationError, model_validator

from app.services.supabase_client import get_supabase_raw

from .order_tables import ORDER_STATUSES, MAX_BYTES, MAX_ROWS, check_mapping, map_rows, read_tables


class Line(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True, extra="forbid")
    order: str = Field(min_length=1, max_length=120)
    line: str = Field(min_length=1, max_length=120)
    sku: str = Field(default="", max_length=120)
    name: str = Field(min_length=1, max_length=300)
    quantity: int | None = Field(default=None, ge=1, le=1000000)
    pack: int | None = Field(default=None, ge=1, le=1000000)
    status: str = Field(default="unknown", min_length=1, max_length=10000)
    source_file: str = Field(max_length=240)
    source_sheet: str = Field(default="", max_length=160)
    source_row: int = Field(ge=1)

    @model_validator(mode="after")
    def bounded_units(self):
        if self.quantity is not None and self.pack is not None and self.quantity * self.pack > 1000000000:
            raise ValueError("Ordered unit count exceeds the supported range.")
        return self


class Receipt(BaseModel):
    model_config = ConfigDict(extra="forbid")
    request_id: UUID
    quantity: int = Field(ge=1, le=1000000000)
    action: Literal["receive", "already_counted", "cancel"]
    inventory_id: UUID | None = None
    item_id: UUID | None = None
    space_id: UUID | None = None

    @model_validator(mode="after")
    def destination(self):
        required = self.action != "cancel"
        if (
            (not required and self.space_id is not None)
            or required != (self.item_id is not None)
            or required != (self.inventory_id is not None)
        ):
            raise ValueError(
                "Choose a destination item for each receipt or reconciliation."
            )
        return self


def preview(data, filename, assignments=None, pasted=None):
    if not data or len(data) > MAX_BYTES:
        raise HTTPException(413, "Choose a nonempty file up to 10 MB.")
    name = PurePosixPath(filename or "").name
    if len(name) > 240:
        raise HTTPException(422, "Shorten the spreadsheet filename.")
    if pasted:
        raise HTTPException(422, "Upload a spreadsheet to import order lines.")
    try:
        tables = read_tables(data, name)
        if not tables:
            raise ValueError("The spreadsheet has no data rows.")
        if len(tables) > 32 or sum(len(t["records"]) for t in tables) > MAX_ROWS + len(
            tables
        ):
            raise HTTPException(
                413, "Import up to 500 order lines and 32 sheets at a time."
            )
        if assignments is None:
            assignments = [
                {"header": t["header"], "mapping": t["suggestions"]} for t in tables
            ]
        if not isinstance(assignments, list) or len(assignments) != len(tables):
            raise ValueError("Review the column mapping for each sheet.")
        rows = []
        for t, cfg in zip(tables, assignments):
            if cfg is None:
                continue
            if (
                not isinstance(cfg, dict)
                or not isinstance(cfg.get("mapping"), dict)
                or type(cfg.get("header")) is not int
            ):
                raise ValueError(
                    "Choose a header row and source columns for each included sheet."
                )
            rows.extend(map_rows(t, cfg["header"], cfg["mapping"]))
    except (
        zipfile.BadZipFile,
        RuntimeError,
        NotImplementedError,
        OSError,
        csv.Error,
        UnicodeError,
    ):
        raise HTTPException(
            422,
            "This file could not be opened. Check its encoding, format or encryption.",
        ) from None
    except ValueError as exc:
        raise HTTPException(422, str(exc)) from None
    return {
        "digest": hashlib.sha256(data).hexdigest(),
        "filename": name,
        "rows": rows,
        "tables": tables,
        "assignments": assignments,
        "documents": [],
    }


def isolated_preview(data, filename, assignments=None, pasted=None):
    """Bound spreadsheet parser resource use outside the API process."""
    import base64

    if not data or len(data) > MAX_BYTES:
        raise HTTPException(413, "Choose a nonempty file up to 10 MB.")
    env = {
        "PATH": os.defpath,
        "PYTHONPATH": os.pathsep.join(str(p) for p in sys.path if p),
    }
    request = {
        "data": base64.b64encode(data).decode("ascii"),
        "filename": filename,
        "assignments": assignments,
        "pasted": pasted,
    }
    try:
        child = subprocess.run(
            [sys.executable, "-m", "app.services.commerce.order_reader"],
            input=json.dumps(request).encode(),
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            timeout=18,
            cwd=Path(__file__).resolve().parents[3],
            env=env,
        )
        if child.returncode == 0:
            response = json.loads(child.stdout)
            if "result" in response:
                return response["result"]
            raise HTTPException(response["status"], response["detail"])
    except (subprocess.TimeoutExpired, ValueError):
        pass
    raise HTTPException(
        422, "This document could not be read within the supported limits."
    )


def reviewed(rows, source, *, historical=False):
    if not 1 <= len(rows) <= MAX_ROWS:
        raise HTTPException(422, "Review between 1 and 500 order lines.")
    allowed = {}
    for t, cfg in zip(source["tables"], source["assignments"]):
        if cfg is None:
            continue
        headers = check_mapping(t, cfg["header"], cfg["mapping"])
        for record in t["records"]:
            if record["number"] > cfg["header"]:
                allowed[(t["file"], t["sheet"], record["number"])] = {
                    "headers": headers,
                    "cells": record["cells"],
                    "mapping": cfg["mapping"],
                    "header_row": cfg["header"],
                }
    seen, positions = {}, set()
    clean = []
    for raw in rows:
        try:
            values = dict(raw) if isinstance(raw, dict) else raw
            if isinstance(values, dict):
                for field in ("quantity", "pack"):
                    if values.get(field) == "":
                        values[field] = None
            row = Line.model_validate(values)
        except ValidationError:
            raise HTTPException(
                422,
                "Check every order number, line ID, description, status, quantity and units per pack.",
            ) from None
        pos = (row.source_file, row.source_sheet, row.source_row)
        if pos not in allowed:
            raise HTTPException(
                422, "Select a row or attached document included in the review."
            )
        original = allowed[pos]
        if row.status not in ORDER_STATUSES:
            status_col = original["mapping"].get("status")
            if (not historical or status_col is None or status_col >= len(original["cells"])
                    or row.status != original["cells"][status_col].strip()):
                raise HTTPException(422, f"Row {row.source_row}: choose a supported supplier status for this order.")
        for field, label in (("quantity", "Quantity purchased"), ("pack", "Units per pack")):
            if getattr(row, field) is not None:
                continue
            column = original["mapping"].get(field)
            supplied = column is not None and column < len(original["cells"]) and original["cells"][column].strip()
            if not historical or supplied:
                reason = "to receive an open order" if not historical else "because the source contains a value"
                raise HTTPException(422, f"Row {row.source_row}: enter {label.lower()} {reason}.")
        key = (row.order, row.line)
        if pos in positions:
            raise HTTPException(422, "The same source row was selected twice.")
        positions.add(pos)
        record = {**row.model_dump(), "original": allowed.get(pos)}
        if key in seen:
            previous = seen[key]
            if previous["source_file"] == row.source_file or any(
                previous[k] != record[k]
                for k in ("sku", "name", "quantity", "pack", "status")
            ):
                raise HTTPException(
                    422,
                    "Order lines share an identity. Exclude duplicate evidence or supply the distinct vendor line IDs.",
                )
            previous.setdefault("supporting_sources", []).append(
                {
                    k: record[k]
                    for k in ("source_file", "source_sheet", "source_row", "original")
                }
            )
        else:
            seen[key] = record
            clean.append(record)
    return clean


def rpc(actor, org, action, data):
    try:
        return (
            get_supabase_raw()
            .rpc(
                "findez_supplier_orders",
                {
                    "p_actor": str(actor),
                    "p_org": str(org),
                    "p_action": action,
                    "p_data": data,
                },
            )
            .execute()
            .data
        )
    except APIError as exc:
        errors = {
            "42501": (403, "Access to these orders or the selected Space is required."),
            "P0002": (404, "The order line or destination could not be found."),
            "40001": (
                409,
                "The order or receipt conflicts with an existing record. Refresh before retrying.",
            ),
            "23514": (
                422,
                "Check the remaining order quantity and the selected inventory record.",
            ),
        }
        status, message = errors.get(
            exc.code, (503, "Order storage is unavailable. Please retry.")
        )
        raise HTTPException(status, message) from None


class EvidenceQuery(BaseModel):
    query: str = Field(default="", max_length=200)
    offset: int = Field(default=0, ge=0, le=1000000)


def evidence(actor, world, query="", offset=0, space_id=None):
    if world == "personal":
        return {"scope": "organization_orders_only"}
    return rpc(
        actor,
        world,
        "search",
        {
            "query": query,
            "offset": offset,
            "space_id": str(space_id) if space_id else None,
        },
    )
