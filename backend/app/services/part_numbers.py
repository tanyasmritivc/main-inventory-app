"""Choose the next number in the dominant numbered series of a Space."""
import re
from collections import Counter

from app.services.supabase_client import get_supabase_admin


def next_number(rows):
    series = Counter()
    largest = {}
    for row in rows:
        code = (row.get('part_number') or '').strip()
        if not code:
            # Older imports used the name column for part identifiers.
            code = (row.get('name') or '').strip()
        match = re.fullmatch(r'([A-Za-z][A-Za-z0-9._/-]*?)([0-9]+)', code)
        if not match or len(code) > 99:
            continue
        prefix, digits = match.groups()
        key = prefix.upper()
        series[key] += 1
        entry = (int(digits), len(digits), prefix)
        largest[key] = max(largest.get(key, entry), entry)
    if not series:
        return 'PN-001'
    key = min(series, key=lambda k: (-series[k], k))
    maximum, width, prefix = largest[key]
    return prefix + str(maximum + 1).zfill(width)


def suggest(user_id, location):
    client = get_supabase_admin()

    pattern = location.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")

    def records():
        offset = 0
        while True:
            page = (client.table('items').select('name,part_number,location').eq('user_id', user_id)
                    .ilike('location', pattern).order('item_id').range(offset, offset + 499).execute().data or [])
            yield from (row for row in page if str(row.get('location') or '').casefold() == location.casefold())
            if len(page) < 500:
                return
            offset += len(page)

    return next_number(records())
