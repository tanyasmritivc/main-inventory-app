"""Real product references only. No generated images or category fallback."""
import asyncio
import re
import httpx
from urllib.parse import urlsplit
from app.services.catalog_service import barcode_candidates
from app.services.supabase_client import get_supabase_raw


def public_https(value):
    import ipaddress
    if not isinstance(value, str) or len(value) > 2000:
        return False
    try:
        parsed = urlsplit(value)
        port = parsed.port
        host = parsed.hostname or ''
    except ValueError:
        return False
    if parsed.scheme != 'https' or parsed.username or parsed.password or port not in (None, 443):
        return False
    if '.' not in host or host.endswith(('.local', '.internal', '.localhost')):
        return False
    try:
        return ipaddress.ip_address(host).is_global
    except ValueError:
        return True


def product_evidence(item):
    """Read named identifiers from original columns without guessing from prose."""
    result = dict(item)
    aliases = {
        'barcode': {'barcode', 'upc', 'ean', 'gtin', 'isbn13', 'isbn', 'ean13', 'upca'},
        'product_title': {'productname', 'producttitle', 'itemname', 'productdescription', 'partdescription', 'itemdescription', 'itemtitle', 'name', 'title'},
        'sku': {'sku', 'stockkeepingunit'},
        'row_photo': {'productimageurl', 'imageurl', 'photourl', 'productphotourl'},
        'product_url': {'producturl', 'productlink'},
        'brand': {'brand', 'manufacturer'},
        'part_number': {'partnumber', 'manufacturerpartnumber', 'mpn', 'modelnumber'},
        'vendor': {'vendorname', 'vendor', 'suppliername'},
        'vendor_part': {'vendorpart', 'vendorpartnumber', 'supplierpart', 'supplierpartnumber'},
    }
    fields = (item.get('import_data') or {}).get('fields') or []
    for key, names in aliases.items():
        if str(result.get(key) or '').strip():
            continue
        values = {str(field.get('value') or '').strip() for field in fields
                  if isinstance(field, dict) and
                  re.sub(r'[^a-z0-9]', '', str(field.get('name') or '').lower()) in names}
        values.discard('')
        if len(values) == 1:
            result[key] = values.pop()
    return result


def photo_brand(value):
    # Common spelling on imported robotics parts lists.
    brand = ' '.join(str(value or '').casefold().replace('®', '').split())
    return 'gobilda' if brand == 'gobuilda' else brand


def catalog_photo(item):
    db = get_supabase_raw()
    barcode = str(item.get('barcode') or '').strip()
    brand, part = str(item.get('brand') or ''), str(item.get('part_number') or '').strip()
    query = db.table('parts_catalog').select('*').eq('verification_status', 'verified')
    basis = 'exact_name'
    if barcode:
        query = query.in_('barcode', barcode_candidates(barcode)); basis = 'barcode'
    elif brand and part:
        query = query.eq('part_number', part); basis = 'brand_and_part_number'
    else:
        name = str(item.get('product_title') or item.get('name') or '').strip()
        if not name:
            return {'reason': 'Add a product name, barcode or manufacturer part number.'}
        query = query.eq('canonical_name', name)
    candidates = query.limit(3).execute().data or []
    if basis == 'brand_and_part_number':
        candidates = [r for r in candidates if photo_brand(r.get('brand')) == photo_brand(brand)]
    # The item's part number may be an internal stock code. The supplier's
    # number is separate evidence only when the supplier is the catalog maker.
    vendor = item.get('vendor')
    vendor_part = item.get('vendor_part')
    if (not candidates and not barcode and vendor and vendor_part
            and (not brand or photo_brand(vendor) == photo_brand(brand))):
        rows = (db.table('parts_catalog').select('*').eq('verification_status', 'verified')
                .eq('part_number', vendor_part).limit(3).execute().data or [])
        candidates = [row for row in rows if photo_brand(row.get('brand')) == photo_brand(vendor)]
        basis = 'vendor_and_part_number'
    if len(candidates) == 1:
        row = candidates[0]
        if brand and row.get('brand') and photo_brand(brand) != photo_brand(row['brand']):
            return {'reason': 'The product reference has a conflicting brand. Check the exact identifier.'}
        if basis == 'exact_name':
            # A unique category label is not evidence of an exact product.
            name = str(item.get('product_title') or item.get('name') or '').casefold()
            model = str(row.get('part_number') or '').strip().casefold()
            maker = str(row.get('brand') or '').strip().casefold()
            if not model or not maker or not all(re.search(r'(?<!\w)' + re.escape(token) + r'(?!\w)', name) for token in (model, maker)):
                return {'reason': 'The name does not identify an exact model. Add a barcode or manufacturer and part number.'}
        source = row.get('product_url') or row.get('source_url')
        image = row.get('image_url')
        if public_https(image) and public_https(source):
            return {'image_url': image, 'source_url': source, 'product_name': row.get('canonical_name'),
                    'identity': {'barcode': barcode or None, 'brand': row.get('brand'), 'part_number': row.get('part_number')},
                    'match_basis': basis, 'confidence': 'high' if basis != 'exact_name' else 'medium',
                    'reason': 'Verified catalog product reference. Confirm the model and variant before approving.',
                    'real_product_photo': True}


async def photo_candidates(item):
    item = product_evidence(item)
    barcode = str(item.get('barcode') or '').strip()
    brand, part = item.get('brand'), item.get('part_number')
    from .product_sources import candidate, haas_photo, linked_product_photo, retail_photo, title_of
    if public_https(item.get('row_photo')):
        source = item.get('product_url')
        yield candidate(title_of(item), item['row_photo'], source if public_https(source) else item['row_photo'],
                         'imported_product_photo', barcode=barcode or None, brand=brand or None, model=part or item.get('sku'))
    # Book covers are indexed by edition, which disambiguates bindings and translations.
    if barcode.startswith(('978', '979')) and re.fullmatch(r'[0-9]{13}', barcode):
        yield candidate('Book cover for ISBN ' + barcode,
                        f'https://covers.openlibrary.org/b/isbn/{barcode}-L.jpg?default=false',
                        f'https://openlibrary.org/isbn/{barcode}', 'isbn_edition', barcode=barcode)
    catalog = catalog_photo(item) or {}
    if catalog.get('image_url'):
        yield catalog
    outage = False
    if (not item.get('import_data') and not barcode and not (brand and part)
            and not item.get('product_title') and len(str(item.get('name') or '').split()) >= 2):
        from .product_sources import public_product_terms
        title = await asyncio.to_thread(public_product_terms, item['name'])
        if title:
            item['product_title'] = title
    for lookup in (linked_product_photo, haas_photo, retail_photo):
        try:
            result = await lookup(item)
        except (httpx.HTTPError, OSError, ValueError):
            outage = True
            continue
        if result:
            alternates = result.pop('alternate_photos', [])
            yield result
            for image in alternates:
                yield {**result, 'image_url': image}
    if barcode and barcode.isascii() and barcode.isdigit() and len(barcode) in (8, 12, 13, 14):
        # Reuse the configured existing product provider. It receives only the
        # barcode, never private notes or spreadsheet rows.
        from app.api.routes.items import lookup_go_upc, lookup_openfoodfacts
        for lookup, source in (
            (lookup_go_upc, f'https://go-upc.com/search?q={barcode}'),
            (lookup_openfoodfacts, f'https://world.openfoodfacts.org/product/{barcode}'),
        ):
            try:
                row = await lookup(barcode)
            except (httpx.HTTPError, OSError, ValueError):
                outage = True
                continue
            if not row or row.get('barcode') not in barcode_candidates(barcode) or not public_https(row.get('image_url')):
                continue
            if brand and row.get('brand') and photo_brand(brand) != photo_brand(row['brand']):
                continue
            yield candidate(row.get('name'), row['image_url'], source, 'barcode', barcode=barcode, brand=row.get('brand'))
    if outage:
        yield {'source_unavailable': True, 'reason': 'A product source was unavailable. Retry to check for another photo.'}
        return
    yield {'reason': catalog.get('reason') or 'No unique product photo found. Add a product photo link, barcode, or brand and model.'}


async def suggest(item):
    """Return the first source for callers inspecting match evidence."""
    return await anext(photo_candidates(item))
