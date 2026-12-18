"""Render a standalone private operator dashboard. No analytics or external assets."""

import argparse
import json
from pathlib import Path


def build(data, probes, output, *, prompts=None, diagnostics=()):
    content = Path(__file__).with_name("dashboard.html").read_text()
    payload = json.dumps(
        {"benchmark": data, "probes": probes, "prompts": prompts, "diagnostics": diagnostics}, separators=(",", ":")
    ).replace("<", "\\u003c")
    output.write_text(content.replace("/*DATA*/null", payload))


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("benchmark", type=Path)
    p.add_argument("probes", type=Path)
    p.add_argument("output", type=Path)
    a = p.parse_args()
    build(
        json.loads(a.benchmark.read_text()), json.loads(a.probes.read_text()), a.output
    )
