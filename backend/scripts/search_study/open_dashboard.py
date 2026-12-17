"""Copy the last published private dashboard over operator SSH and open locally."""

import os
from pathlib import Path
import subprocess
import webbrowser

if __name__ == "__main__":
    os.umask(0o077)
    folder = Path.home() / "Projects/findez-release-archives/search-intelligence-dec16"
    folder.mkdir(parents=True, exist_ok=True, mode=0o700)
    path = folder / "live-dashboard.html"
    tmp = path.with_suffix(".tmp")
    subprocess.run(
        [
            "scp",
            "-q",
            "-o",
            "BatchMode=yes",
            "findez:/home/ubuntu/findez-compare-dec16/intelligence/reports/dashboard.html",
            str(tmp),
        ],
        check=True,
    )
    tmp.replace(path)
    webbrowser.open(path.as_uri())
