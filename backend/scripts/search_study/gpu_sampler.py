"""Run on the GPU host during a study. Write timestamped hardware samples as CSV."""

import argparse
import csv
from datetime import datetime, timezone
import subprocess
import time


def collect(out, seconds):
    with open(out, "x", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["utc", "gpu_index", "util_pct", "memory_mib", "power_w"])
        until = time.monotonic() + seconds
        while time.monotonic() < until:
            raw = subprocess.check_output(
                [
                    "nvidia-smi",
                    "--query-gpu=index,utilization.gpu,memory.used,power.draw",
                    "--format=csv,noheader,nounits",
                ],
                text=True,
                timeout=5,
            )
            now = datetime.now(timezone.utc).isoformat()
            for row in csv.reader(raw.splitlines()):
                writer.writerow([now, *row])
            f.flush()
            time.sleep(1)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("output")
    p.add_argument("--seconds", type=int, default=600)
    a = p.parse_args()
    collect(a.output, a.seconds)
