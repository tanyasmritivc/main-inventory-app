"""Publish sanitized shadow results atomically; the API never waits for these runs."""

import argparse
import hashlib
import json
import os
from pathlib import Path
from tempfile import TemporaryDirectory

from benchmark import main as compare
from dashboard import build
from snapshot import capture, save
from prompt_history import load_history


def publish(root):
    os.umask(0o077)
    public = root / "reports"
    public.mkdir(mode=0o700, parents=True, exist_ok=True)
    with TemporaryDirectory(dir=root) as tmp:
        tmp = Path(tmp)
        private = tmp / "snapshot.json"
        capture(private)
        data = json.loads(private.read_text())
        # Timing samples vary per read. Inventory membership, rows, filters, and
        # references all participate, including deletions and revoked access.
        identity = {
            "version": "2026-12-16.2",
            "cases": data["cases"],
            "groups": {k: v["groups"] for k, v in data["snapshots"].items()},
        }
        stamp = hashlib.sha256(
            json.dumps(identity, sort_keys=True).encode()
        ).hexdigest()
        previous = public / "benchmark.json"
        if previous.is_file():
            last = json.loads(previous.read_text())
            if last.get("study_input_sha256") == stamp:
                last["days"] = data["days"]
                output = last
            else:
                output = None
        else:
            output = None
        if output is None:
            compare(private, tmp / "out.json")
            output = json.loads((tmp / "out.json").read_text())
            output["study_input_sha256"] = stamp
        probe = json.loads((root / "probes-final.json").read_text())
        diagnostics = [json.loads(file.read_text()) for file in sorted((root / "diagnostics").glob("*.json"))]
        build(output, probe, tmp / "dashboard.html", prompts=load_history(root / "prompt-probes"),
              diagnostics=diagnostics)
        save(previous, output)
        (tmp / "dashboard.html").replace(public / "dashboard.html")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("root", type=Path)
    publish(p.parse_args().root)
