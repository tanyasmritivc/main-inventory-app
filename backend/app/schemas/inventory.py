from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.services.camera_barcode import internal_item_id


class AddItemRequest(BaseModel):
    name: str = Field(max_length=200)
    category: str = Field(max_length=100)
    subcategory: str | None = Field(default=None, max_length=100)
    brand: str | None = Field(default=None, max_length=100)
    part_number: str | None = Field(default=None, max_length=100)
    tags: list[Annotated[str, Field(max_length=50)]] | None = Field(default=None, max_length=20)
    quantity: int = Field(ge=0, le=100000)
    location: str = Field(max_length=200)
    image_url: str | None = Field(default=None, max_length=2000)
    barcode: str | None = Field(default=None, max_length=100)
    purchase_source: str | None = Field(default=None, max_length=200)
    notes: str | None = Field(default=None, max_length=2000)


class AddItemResponse(BaseModel):
    item: dict


class SearchItemsRequest(BaseModel):
    query: str = Field(max_length=500)


class SearchSelection(BaseModel):
    receipt: UUID
    item: UUID


class SearchItemsResponse(BaseModel):
    search_receipt: str | None = None
    items: list[dict]
    parsed: dict


class DeleteItemResponse(BaseModel):
    deleted: bool


class ExtractFromImageResponse(BaseModel):
    extracted: dict
    image_url: str


class ProcessBarcodeRequest(BaseModel):
    barcode: str = Field(max_length=100)


class ProcessBarcodeResponse(BaseModel):
    result: dict


class BarcodeLookupRequest(BaseModel):
    barcode: str = Field(min_length=1, max_length=100)

    @field_validator('barcode', mode='before')
    @classmethod
    def normalize_item_label(cls, value):
        # Printed links can exceed the product barcode limit. Only their item
        # ID is needed by the existing permission-checked lookup.
        if isinstance(value, str) and len(value) <= 2048:
            return internal_item_id(value) or value
        return value


class BarcodeLookupResponse(BaseModel):
    barcode: str | None = None
    name: str | None = None
    brand: str | None = None
    model: str | None = None
    category: str | None = None
    image_url: str | None = None
    found_in_inventory: bool = False
    existing_item: dict | None = None


class UpdateItemRequest(BaseModel):
    item_id: str = Field(max_length=36)
    name: str | None = Field(default=None, max_length=200)
    category: str | None = Field(default=None, max_length=100)
    subcategory: str | None = Field(default=None, max_length=100)
    brand: str | None = Field(default=None, max_length=100)
    part_number: str | None = Field(default=None, max_length=100)
    tags: list[Annotated[str, Field(max_length=50)]] | None = Field(default=None, max_length=20)
    quantity: int | None = Field(default=None, ge=0, le=100000)
    location: str | None = Field(default=None, max_length=200)
    image_url: str | None = Field(default=None, max_length=2000)
    barcode: str | None = Field(default=None, max_length=100)
    purchase_source: str | None = Field(default=None, max_length=200)
    notes: str | None = Field(default=None, max_length=2000)


class UpdateItemResponse(BaseModel):
    item: dict


class ItemPhoto(BaseModel):
    photo_id: str
    image_url: str = Field(max_length=2000)
    is_primary: bool = False
    created_at: datetime | None = None


class ItemPhotosResponse(BaseModel):
    photos: list[ItemPhoto]


class ItemPhotoMutationResponse(ItemPhotosResponse):
    item: dict


class VerifiedCatalogMatch(BaseModel):
    catalog_id: str
    verified: bool = True
    source: str = Field(default="manufacturer", max_length=50)
    product_url: str | None = Field(default=None, max_length=1000)
    source_url: str | None = Field(default=None, max_length=1000)
    specifications: dict = Field(default_factory=dict)
    compatibility: dict = Field(default_factory=dict)


class VerifiedCatalogPart(BaseModel):
    catalog_id: str
    canonical_name: str
    brand: str
    category: str
    subcategory: str | None = None
    part_number: str
    description: str | None = None
    product_url: str | None = None
    source_url: str | None = None
    specifications: dict = Field(default_factory=dict)
    compatibility: dict = Field(default_factory=dict)
    verification_status: str


class CompatibleCatalogPart(BaseModel):
    catalog_id: str
    canonical_name: str
    brand: str
    part_number: str
    product_url: str | None = None
    shared_interfaces: list[str] = Field(default_factory=list)


class CatalogCompatibilityResponse(BaseModel):
    interfaces: list[str] = Field(default_factory=list)
    matches: list[CompatibleCatalogPart] = Field(default_factory=list)


class ScanEvidence(BaseModel):
    quantity_unit: str | None = Field(default=None, max_length=40)
    quantity_note: str | None = Field(default=None, max_length=200)
    quantity_basis: str | None = Field(default=None, max_length=30)
    quantity_confidence: float | None = Field(default=None, ge=0, le=1)
    grouped_observations: int | None = Field(default=None, ge=1, le=200)
    identification_reasoning: str | None = Field(default=None, max_length=700)
    identity_confidence: float | None = Field(default=None, ge=0, le=1)
    ocr_text: str | None = Field(default=None, max_length=500)
    ocr_confidence: float | None = Field(default=None, ge=0, le=1)
    length_mm: float | None = Field(default=None, ge=0)
    width_mm: float | None = Field(default=None, ge=0)
    measurement_confidence: str | None = Field(default=None, max_length=20)
    measurement_method: str | None = Field(default=None, max_length=20)
    measurement_assumption: str | None = Field(default=None, max_length=500)
    barcode_symbology: str | None = Field(default=None, max_length=50)
    barcode_confidence: float | None = Field(default=None, ge=0, le=1)
    detection_confidence: float | None = Field(default=None, ge=0, le=1)
    review_reasons: list[Annotated[str, Field(max_length=120)]] = Field(
        default_factory=list, max_length=10
    )
    warnings: list[Annotated[str, Field(max_length=160)]] = Field(
        default_factory=list, max_length=10
    )
    needs_review: bool = False


class ImportField(BaseModel):
    name: str = Field(max_length=1000)
    value: str | int | float | bool | None = None


class ImportData(BaseModel):
    filename: str = Field(max_length=500)
    sheet: str = Field(max_length=500)
    fields: list[ImportField] = Field(max_length=500)


class ExtractedInventoryItem(BaseModel):
    import_data: ImportData | None = None
    purchase_source: str | None = Field(default=None, max_length=200)
    client_request_id: str | None = Field(default=None, min_length=1, max_length=100, pattern=r'^[A-Za-z0-9_-]+$')
    name: str = Field(max_length=200)
    category: str = Field(max_length=100)
    subcategory: str | None = Field(default=None, max_length=100)
    quantity: int = Field(default=1, ge=0, le=100000)
    brand: str | None = Field(default=None, max_length=100)
    part_number: str | None = Field(default=None, max_length=100)
    barcode: str | None = Field(default=None, max_length=100)
    tags: list[Annotated[str, Field(max_length=50)]] | None = Field(default=None, max_length=20)
    confidence: float | None = Field(default=None, ge=0, le=1)
    image_url: str | None = Field(default=None, max_length=2000)
    source_frame_url: str | None = Field(default=None, max_length=2000)
    notes: str | None = Field(default=None, max_length=2000)
    location: str | None = Field(default=None, max_length=200)
    catalog_match: VerifiedCatalogMatch | None = None
    scan_evidence: ScanEvidence | None = None
    review_id: str | None = Field(default=None, max_length=36)
    review_status: str | None = Field(default=None, max_length=20)
    review_token: str | None = Field(default=None, max_length=40000)


class SaveCapturePreviewRequest(ExtractedInventoryItem):
    model_config = ConfigDict(extra="forbid")
    review_token: str = Field(min_length=1, max_length=40000)


class MultiExtractSummary(BaseModel):
    total_detected: int
    categories: dict
    identified_count: int | None = None
    unknown_count: int | None = None
    measured_count: int | None = None
    ocr_text_count: int | None = None
    partial: bool = False


class MultiExtractFromImageResponse(BaseModel):
    items: list[ExtractedInventoryItem]
    summary: MultiExtractSummary


class BulkCreateRequest(BaseModel):
    items: list[ExtractedInventoryItem] = Field(max_length=200)


class BulkCreateResponse(BaseModel):
    inserted: list[dict]
    failures: list[dict]
    accepted_indices: list[int] = Field(default_factory=list)


class ReviewItemUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str | None = Field(default=None, min_length=1, max_length=200)
    category: str | None = Field(default=None, min_length=1, max_length=100)
    subcategory: str | None = Field(default=None, max_length=100)
    quantity: int | None = Field(default=None, ge=0, le=100000)
    brand: str | None = Field(default=None, max_length=100)
    part_number: str | None = Field(default=None, max_length=100)
    barcode: str | None = Field(default=None, max_length=100)
    tags: list[Annotated[str, Field(max_length=50)]] | None = Field(
        default=None, max_length=20
    )
    confidence: float | None = Field(default=None, ge=0, le=1)
    image_url: str | None = Field(default=None, max_length=2000)
    notes: str | None = Field(default=None, max_length=2000)
    location: str | None = Field(default=None, max_length=200)


class ResolveReviewItemRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=1, max_length=200)
    category: str = Field(min_length=1, max_length=100)
    subcategory: str | None = Field(default=None, max_length=100)
    quantity: int = Field(default=1, ge=0, le=100000)
    brand: str | None = Field(default=None, max_length=100)
    part_number: str | None = Field(default=None, max_length=100)
    barcode: str | None = Field(default=None, max_length=100)
    tags: list[Annotated[str, Field(max_length=50)]] | None = Field(
        default=None, max_length=20
    )
    confidence: float | None = Field(default=None, ge=0, le=1)
    image_url: str | None = Field(default=None, max_length=2000)
    notes: str | None = Field(default=None, max_length=2000)
    location: str = Field(min_length=1, max_length=200)


class ReviewItemRecord(BaseModel):
    """Client-safe review record; internal owner/source keys never leave the API."""

    review_id: str = Field(max_length=36)
    status: Literal["pending", "resolved", "dismissed"]
    source_kind: Literal["photo_scan", "barcode", "spreadsheet", "manual"]
    name: str = Field(max_length=200)
    category: str = Field(max_length=100)
    subcategory: str | None = Field(default=None, max_length=100)
    quantity: int = Field(ge=0, le=100000)
    brand: str | None = Field(default=None, max_length=100)
    part_number: str | None = Field(default=None, max_length=100)
    barcode: str | None = Field(default=None, max_length=100)
    tags: list[Annotated[str, Field(max_length=50)]] | None = Field(
        default=None, max_length=20
    )
    confidence: float | None = Field(default=None, ge=0, le=1)
    image_url: str | None = Field(default=None, max_length=2000)
    source_frame_url: str | None = Field(default=None, max_length=2000)
    notes: str | None = Field(default=None, max_length=2000)
    location: str | None = Field(default=None, max_length=200)
    catalog_match: VerifiedCatalogMatch | None = None
    scan_evidence: ScanEvidence = Field(default_factory=ScanEvidence)
    created_at: datetime
    updated_at: datetime


class ReviewItemResponse(BaseModel):
    review_item: ReviewItemRecord


class ReviewItemsResponse(BaseModel):
    items: list[ReviewItemRecord]
    pending_count: int


class ResolveReviewItemResponse(BaseModel):
    item: dict
