#!/usr/bin/env python3
"""Replace the build-info paragraph in an HTML file.

The element is found by its id, not by its text, so edits to the page do not
break the update. If the element is missing, it is inserted before </main>.
"""

import argparse
import os
import re
import sys
from pathlib import Path

PATTERN = re.compile(
    r"""
    (<p[^>]*\bid=["']build-info["'][^>]*>)
    .*?
    (</p>)
    """,
    re.S | re.X,
)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", nargs="?", default="app/index.html")
    parser.add_argument("destination", nargs="?", default="-")
    args = parser.parse_args()

    build_info = os.environ.get("BUILD_INFO")
    if not build_info:
        print("ERROR: BUILD_INFO is not set", file=sys.stderr)
        return 1

    html = Path(args.source).read_text()

    if PATTERN.search(html):
        updated = PATTERN.sub(
            lambda match: match.group(1) + build_info + match.group(2),
            html,
            count=1,
        )
    elif "</main>" in html:
        updated = html.replace(
            "</main>",
            f'  <p id="build-info">{build_info}</p>\n  </main>',
            1,
        )
    else:
        print(
            'ERROR: no <p id="build-info"> element and no </main> tag found',
            file=sys.stderr,
        )
        return 1

    if args.destination == "-":
        print(updated)
    else:
        Path(args.destination).write_text(updated)
        print(f"Updated {args.destination}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())