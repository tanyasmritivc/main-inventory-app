"""Operator report for the FindEZ service journal. Requires only Python 3."""
import argparse
import json
import math
import subprocess

MARKER = "findez_search_timing_v1 "


def distribution(values, unit, divisor=1):
    if not values:
        return "—", "—"
    ordered = sorted(values)
    return tuple(f"{ordered[math.ceil(p * len(ordered)) - 1] / divisor:.2f} {unit}"
                 for p in (0.50, 0.95))


def report(lines):
    searches, answers = [], []
    failed = 0
    for line in lines:
        _, marker, payload = line.partition(MARKER)
        if not marker:
            continue
        try:
            event = json.loads(payload)
        except ValueError:
            continue
        if event["event"] == "lookup":
            if event["ok"]:
                searches.append(event)
            else:
                failed += 1
        elif event["event"] == "answer":
            answers.append(event["elapsed_ms"])
    fallback = [s for s in searches if s["fallback_calls"]]
    rows = [
        ("Keyword path (estimated)", [s["baseline_ms"] for s in searches], "ms", 1),
        ("Live search", [s["live_ms"] for s in searches], "ms", 1),
        ("Extra time when fallback ran", [s["extra_ms"] for s in fallback], "ms", 1),
        ("Full answer on server", answers, "s", 1000),
    ]
    print(f"{'Timing':32} {'Count':>7} {'Median':>14} {'95th pct':>14}")
    for name, times, unit, divisor in rows:
        median, tail = distribution(times, unit, divisor)
        print(f"{name:32} {len(times):7} {median:>14} {tail:>14}")
    lexical = sum(s["keyword_hits"] > 0 for s in searches)
    recovered = sum(s["keyword_hits"] == 0 and s["related_hits"] > 0 for s in searches)
    print(f"\nReturned results: keyword {lexical}/{len(searches)}, live {lexical + recovered}/{len(searches)}.")
    print(f"Qwen supplied alternatives on {recovered} otherwise empty lookups. Failed lookups: {failed}.")
    if searches:
        s = searches[-1]
        print(f"Latest successful lookup: keyword estimate {s['baseline_ms']:.2f} ms, "
              f"live {s['live_ms']:.2f} ms, fallback {s['extra_ms']:.2f} ms.")
    else:
        print("Waiting for a completed Ask inventory search in this window.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--since", default="24 hours ago", help="journal time window (default: 24 hours ago)")
    args = parser.parse_args()
    print(f"FindEZ search performance since {args.since}\n")
    command = ["journalctl", "--unit=findez", "--no-pager", "-o", "cat",
               "--since", args.since, "--grep", MARKER]
    with subprocess.Popen(command, stdout=subprocess.PIPE, text=True) as journal:
        report(journal.stdout)
        status = journal.wait()
    # journalctl --grep returns 1 when the window contains no matching records.
    if status not in (0, 1):
        raise SystemExit(status)


if __name__ == "__main__":
    main()
