import base64
import io
import json
from types import SimpleNamespace as NS
from unittest.mock import patch

import pytest
from PIL import Image

from app.services import direct_photo_extraction as direct
from app.schemas.inventory import ExtractedInventoryItem


def photo():
    im = Image.new("RGB", (80, 40), "red")
    exif = im.getexif()
    exif[274] = 6
    exif[270] = "private camera metadata"
    out = io.BytesIO()
    im.save(out, format="JPEG", exif=exif)
    return out.getvalue()


def observation(name="Black screws", count="about 10–12", notes="Overlapping in tray",
                bounds="unknown", category="Hardware"):
    return f"ITEM: {name} | {count} | {notes} | {bounds} | {category}"


def stream(data, finish="stop"):
    text = data if isinstance(data, str) else json.dumps(data)
    yield NS(choices=[NS(delta=NS(content=text[:20]), finish_reason=None)])
    yield NS(choices=[NS(delta=NS(content=text[20:]), finish_reason=finish)])


def test_one_full_photo_stream_has_chat_vision_settings_and_preserves_estimates():
    with patch.object(direct, "get_settings", return_value=NS(findez_chat_vision_model="configured-vision")), \
         patch.object(direct, "gateway_completion", return_value=stream(observation())) as call:
        result = direct.extract(photo(), None, "source")
    call.assert_called_once()
    args = call.call_args.kwargs
    assert args["model"] == "configured-vision" and args["stream"] is True
    assert args["tools"] == [] and args["options"] == {"enabled_tools": [], "max_steps": 1}
    assert args["max_tokens"] == 8192 and args["request_timeout_seconds"] == 35
    content = args["messages"][0]["content"]
    assert len(content) == 2
    encoded = content[1]["image_url"]["url"].split(",", 1)[1]
    with Image.open(io.BytesIO(base64.b64decode(encoded))) as image:
        assert image.size == (40, 80) and not image.getexif()
    item = result["items"][0]
    ExtractedInventoryItem.model_validate(item)
    assert item["category"] == "Hardware"
    assert item["quantity"] == 10 and "10–12" in item["scan_evidence"]["quantity_note"]
    assert item["scan_evidence"]["quantity_basis"] == "estimated_visible"
    assert item["scan_evidence"]["quantity_confidence"] is None
    assert item["scan_evidence"]["needs_review"] and item["location"] is None


@pytest.mark.parametrize("finish", [None, "length", "content_filter", "tool_calls"])
def test_incomplete_stream_never_becomes_a_successful_draft(finish):
    with patch.object(direct, "gateway_completion", return_value=stream("Incomplete line", finish)), \
         pytest.raises(ValueError):
        direct._read_photo(photo())


def test_tools_rejected_and_stream_closed():
    closed = []
    def generated():
        try:
            yield NS(choices=[NS(delta=NS(tool_calls=[NS()]), finish_reason=None)])
        finally:
            closed.append(True)
    with patch.object(direct, "gateway_completion", return_value=generated()), pytest.raises(ValueError):
        direct._read_photo(photo())
    assert closed == [True]


def test_invalid_geometry_retains_identity_with_source_image_and_invalid_row_marks_partial():
    description = "\n".join([observation(bounds="[0.1,0.2,0.4,0.5]"), observation(name="")])
    with patch.object(direct, "gateway_completion", return_value=stream(description)):
        result = direct.extract(photo(), None, "source")
    assert len(result["items"]) == 1 and result["summary"]["partial"]
    assert "Whole source photo" in result["items"][0]["scan_evidence"]["warnings"][0]


def test_two_item_types_in_same_bin_are_not_deduplicated_by_box():
    description = "\n".join([observation(), observation("Silver washers")])
    with patch.object(direct, "gateway_completion", return_value=stream(description)):
        result = direct.extract(photo(), None, None)
    assert [item["name"] for item in result["items"]] == ["Black screws", "Silver washers"]


def test_whole_photo_rows_reuse_the_authorized_source_without_duplicate_uploads():
    description = "\n".join([observation(), observation("Washers")])
    with patch.object(direct, "gateway_completion", return_value=stream(description)), \
         patch("app.services.storage.upload_image") as upload:
        result = direct.extract(photo(), "actor", "owned-source")
    upload.assert_not_called()
    assert all(item["image_url"] == "owned-source" for item in result["items"])


def test_unknown_count_and_guessed_markings_do_not_become_inventory_facts():
    with patch.object(direct, "gateway_completion", return_value=stream(observation(count="unknown"))):
        item = direct.extract(photo(), None, None)["items"][0]
    assert item["quantity"] == 1 and item["scan_evidence"]["quantity_basis"] == "unknown"
    assert item["brand"] is None and item["part_number"] is None
    assert item["scan_evidence"]["length_mm"] is None


def test_table_counts_come_from_quantity_field():
    description = "\n".join([observation("Wheel", "1", "On shelf 900"), observation("Screws", "~10–12")])
    with patch.object(direct, "gateway_completion", return_value=stream(description)):
        items = direct.extract(photo(), None, None)["items"]
    assert [r["quantity"] for r in items] == [1, 10]
    assert [r["scan_evidence"]["quantity_basis"] for r in items] == ["visible_individuals", "estimated_visible"]


def test_only_explicit_auto_extract_uses_new_path():
    import asyncio
    from app.services import photo_extraction
    with patch.object(photo_extraction, "get_settings", return_value=NS(findez_extraction_provider="glm")), \
         patch("app.services.glm_extraction.extract", return_value={"legacy": True}) as legacy, \
         patch.object(direct, "extract", return_value={"direct": True}) as modern:
        assert asyncio.run(photo_extraction.extract_inventory_items(filename="photo", image_bytes=b"x")) == {"legacy": True}
        modern.assert_not_called()
        assert asyncio.run(photo_extraction.extract_inventory_items(filename="photo", image_bytes=b"x", direct_photo=True)) == {"direct": True}
        legacy.assert_called_once()
        modern.assert_called_once()


def test_upload_failure_drains_other_uploads_and_removes_successful_crops():
    description = "\n".join([observation("first"), observation("second")])
    def upload(**args):
        if "fail" not in calls:
            calls.append("fail")
            raise RuntimeError("storage unavailable")
        calls.append("ok")
        return NS(url="private-preview", path="owned-crop")
    calls = []
    with patch.object(direct, "gateway_completion", return_value=stream(description)), \
         patch("app.services.storage.upload_image", side_effect=upload), \
         patch("app.services.storage.delete_image") as delete, pytest.raises(RuntimeError):
        direct.extract(photo(), "actor", None)
    assert sorted(calls) == ["fail", "ok"]
    delete.assert_called_once_with(path="owned-crop")


@pytest.mark.parametrize("bounds", ["unknown", "", "[0,0,1000,1000]", "[150,40,80,200]",
                                    "[0,0,1100,1000]", "[true,0,5,6]", "[.2,.2,.4,.5]"])
def test_unlocated_row_keeps_authorized_source(bounds):
    quote = f"Screws | 8 | Top left in the tray | {bounds}".strip()
    with patch.object(direct, "_stream_text", return_value="ITEM: " + quote), patch("app.services.storage.upload_image") as upload:
        item, = direct.extract(photo(), "actor", "source")["items"]
    assert item["image_url"] == "source" and item["quantity"] == 8
    upload.assert_not_called()


def test_extraction_uploads_original_pixel_crop_and_retains_source_for_second_slide():
    image = Image.new("RGB", (400, 200), "blue")
    from PIL import ImageDraw
    ImageDraw.Draw(image).rectangle((100, 50, 200, 150), fill="red")
    buffer = io.BytesIO(); image.save(buffer, format="JPEG")
    quote = "Black screws | about 10–12 | Top left | [250,250,500,750]"
    uploaded = []
    def upload(**args):
        uploaded.append(args["content"])
        return NS(url="owned-crop", path="crop-path")
    with patch.object(direct, "gateway_completion", return_value=stream("ITEM: " + quote)):
        result = direct.extract(buffer.getvalue(), "actor", "owned-source", upload=upload)
    item = result["items"][0]
    assert item["image_url"] == "owned-crop" and item["source_frame_url"] == "owned-source"
    assert item["quantity"] == 10 and item["scan_evidence"]["quantity_basis"] == "estimated_visible"
    with Image.open(io.BytesIO(uploaded[0])) as crop:
        assert crop.size == (104, 104) and not crop.getexif()
        red, green, blue = crop.getpixel((50, 50))
        assert red > 240 and green < 10 and blue < 10


def test_battery_photo_excludes_incidental_surface():
    battery = "BATMAX camera battery | 1 | At center on a white tabletop. Label: 3.7 V."
    surface = "White surface | 1 | Background only."
    with patch.object(direct, "_stream_text", return_value=f"ITEM: {battery}\nCONTEXT: {surface}") as model:
        items = direct.extract(photo(), None, None)["items"]
    model.assert_called_once()
    assert [(item["name"], item["quantity"], item["scan_evidence"]["quantity_basis"])
            for item in items] == [("BATMAX camera battery", 1, "visible_individuals")]


@pytest.mark.parametrize(("count", "expected", "basis"), [
    ("8", 8, "visible_individuals"), ("about 12", 12, "estimated_visible"),
    ("10-15", 10, "estimated_visible"), ("at least 6", 6, "estimated_visible"),
    ("unknown", 1, "unknown"), ("3.7V", 1, "unknown"), ("15-10", 1, "unknown"),
])
def test_screws_in_a_box_keep_location_and_count_evidence(count, expected, basis):
    observed = f"Screws | {count} | Bottom left in a plastic box."
    with patch.object(direct, "_stream_text", return_value=f"CONTEXT: Plastic box holding screws.\nITEM: {observed}"):
        result = direct.extract(photo(), None, None)
    item, = result["items"]
    assert (item["name"], item["quantity"], item["scan_evidence"]["quantity_basis"]) == (
        "Screws", expected, basis)
    assert "plastic box" in item["notes"] and item["location"] is None
    assert count in item["scan_evidence"]["quantity_note"]


def test_empty_containers_are_inventory_when_they_are_the_photo_subject():
    quote = "Empty storage bins | 3 | Stack of empty bins for sale."
    with patch.object(direct, "_stream_text", return_value="ITEM: " + quote):
        item, = direct.extract(photo(), None, None)["items"]
    assert (item["name"], item["quantity"]) == ("Empty storage bins", 3)


def test_scene_only_photo_returns_empty_without_a_formatter_call():
    with patch.object(direct, "_stream_text", return_value="CONTEXT: A wall and shadows.\nNO ITEMS") as model:
        assert direct._read_photo(b"test") == ([], False)
    model.assert_called_once()


def test_numbers_in_notes_cannot_upgrade_estimate():
    quote = observation("Bolts", "about 12", "The box is marked 100.")
    with patch.object(direct, "_stream_text", return_value=quote):
        rows, _ = direct._read_photo(b"test")
    assert (rows[0].quantity, rows[0].quantity_basis) == (12, "estimated_visible")


def test_reordered_rows_crop_different_objects_from_the_oriented_source():
    upright = Image.new("RGB", (60, 40), "navy")
    from PIL import ImageDraw
    paint = ImageDraw.Draw(upright)
    paint.rectangle((0, 0, 17, 18), fill="red")
    paint.rectangle((30, 20, 59, 39), fill="lime")
    raw = upright.transpose(Image.Transpose.ROTATE_90)
    exif = raw.getexif()
    exif[274] = 6
    buf = io.BytesIO()
    raw.save(buf, format="JPEG", exif=exif)
    first = "Red item | 1 | On desk | [0,0,300,450]"
    second = "Green item | 1 | On desk | [500,500,1000,1000]"
    uploads = {}

    def store(**args):
        name = args["filename"]
        uploads[name] = args["content"]
        return NS(url=name, path=name)

    with patch.object(direct, "_stream_text", return_value=f"ITEM: {second}\nITEM: {first}"):
        result = direct.extract(buf.getvalue(), "actor", "source", upload=store)
    assert result["summary"]["total_detected"] == 2
    for item, channel in zip(result["items"], [1, 0], strict=True):
        assert item["source_frame_url"] == "source"
        with Image.open(io.BytesIO(uploads[item["image_url"]])) as thumb:
            assert thumb.width < upright.width and thumb.height < upright.height
            assert thumb.getpixel((thumb.width // 2, thumb.height // 2))[channel] > 224


def broken_stream(text, mode):
    yield NS(choices=[NS(delta=NS(content=text), finish_reason=None)])
    if mode == "timeout":
        raise direct.httpx.ReadTimeout("timed out")
    if mode == "disconnect":
        raise direct.httpx.RemoteProtocolError("connection closed")
    if mode == "gateway_eof":
        raise RuntimeError("The model stream ended without completion")
    if mode:
        yield NS(choices=[NS(delta=NS(content=None), finish_reason=mode)])


@pytest.mark.parametrize("mode", ["length", "timeout", "disconnect", "gateway_eof", None])
def test_interrupted_vision_keeps_only_complete_observations(mode):
    output = ("ITEM: Gears | unknown | Overlapping pile | [100,200,300,500]\n"
              "ITEM: Washers | about 12 | Loose on bench | unknown\n"
              "ITEM: Bolts | 1 | Partial cou")
    with patch.object(direct, "gateway_completion", return_value=broken_stream(output, mode)) as calls:
        result = direct.extract(photo(), None, "source")
    calls.assert_called_once()
    assert result["summary"]["partial"]
    gears, washers = result["items"]
    assert [gears["name"], washers["name"]] == ["Gears", "Washers"]
    assert gears["scan_evidence"]["quantity_basis"] == "unknown"
    assert washers["quantity"] == 12 and washers["scan_evidence"]["quantity_basis"] == "estimated_visible"
    assert any("Partial" in reason for reason in gears["scan_evidence"]["review_reasons"])


def test_zero_usable_lines_gets_one_bounded_compact_read():
    with patch.object(direct, "gateway_completion", side_effect=[
        broken_stream("ITEM: Screws | 1", "length"),
        stream("ITEM: Washers | unknown | In bin | unknown"),
    ]) as calls:
        rows, partial = direct._read_photo(photo())
    assert partial and [r.name for r in rows] == ["Washers"]
    assert [call.kwargs["request_timeout_seconds"] for call in calls.call_args_list] == [35, 25]


def test_unprefixed_grouped_rows_from_parts_photo_are_reviewable():
    lines = ("SCREWS/BOLTS: unknown | loose pile in bin\n"
             "- **BEARINGS**: 5 | lower tray\n"
             "| Name | Quantity | Location |\n"
             "| Wheel | 1 | upper part of image |\n"
             "CONTEXT: shelf | 1 | background")
    with patch.object(direct, "_stream_text", return_value=lines) as model:
        rows, partial = direct._read_photo(photo())
    model.assert_called_once()
    assert partial
    assert [(row.name, row.quantity) for row in rows] == [
        ("SCREWS/BOLTS", None), ("BEARINGS", 5), ("Wheel", 1)]


def test_finished_unreadable_output_gets_one_smaller_overview():
    image = io.BytesIO()
    Image.new("RGB", (1200, 900)).save(image, format="JPEG")
    with patch.object(direct, "_stream_text", side_effect=[
        "I can see several groups.", "Bearing: 1 | in tray",
    ]) as calls:
        rows, partial = direct._read_photo(image.getvalue())
    assert partial and [row.name for row in rows] == ["Bearing"]
    overview = calls.call_args.args[0][0]["content"][1]["image_url"]["url"]
    with Image.open(io.BytesIO(base64.b64decode(overview.split(",", 1)[1]))) as decoded:
        assert decoded.size == (640, 480)


def test_twice_interrupted_without_a_complete_item_fails():
    with patch.object(direct, "gateway_completion", side_effect=[
        broken_stream("", "length"), broken_stream("NO ITEMS\n", "timeout"),
    ]) as calls, pytest.raises(ValueError):
        direct._read_photo(photo())
    assert calls.call_count == 2


def test_category_and_box_come_from_same_observation():
    description = observation("Bolts", "unknown", bounds="[100,200,300,400]")
    with patch.object(direct, "gateway_completion", return_value=stream(description)) as calls:
        rows, partial = direct._read_photo(b"image")
    calls.assert_called_once()
    assert not partial and rows[0].category == "Hardware"
    assert rows[0].box == [100, 200, 300, 400] and rows[0].quantity is None


@pytest.mark.parametrize("finish", ["content_filter", "tool_calls"])
def test_filtered_or_unexpected_action_stream_never_salvaged(finish):
    with patch.object(direct, "gateway_completion", return_value=broken_stream(
        "ITEM: Bolts | 2 | In tray | unknown\n", finish)) as calls, pytest.raises(ValueError):
        direct._read_photo(b"image")
    calls.assert_called_once()


@pytest.mark.parametrize("names", [["Gears"], ["Gears", "Bolts"]])
def test_ordinary_photo_uses_one_vision_call(names):
    description = "\n".join(observation(name) for name in names)
    with patch.object(direct, "gateway_completion", return_value=stream(description)) as calls:
        rows, partial = direct._read_photo(b"image")
    assert not partial and [r.name for r in rows] == names
    assert [c.kwargs["request_timeout_seconds"] for c in calls.call_args_list] == [35]
