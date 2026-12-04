# SPDX-License-Identifier: MIT
"""Choose QCA-OWRT targets from the firmware actually published for a Beijing day."""

import json
import os
import subprocess
import time
from datetime import datetime
from fnmatch import fnmatchcase
from zoneinfo import ZoneInfo

TARGETS = (
    ("IPQ807X-WIFI-YES", "standard"),
    ("IPQ60XX-WIFI-YES", "standard"),
    ("IPQ807X-WIFI-YES", "ap8220-1g-nand"),
)
REQUIRED_ASSETS = (
    "*-squashfs-factory-*.ubi", "*-squashfs-sysupgrade-*.bin", "*.manifest", "sha256sums",
)


def list_releases():
    endpoint = f"repos/{os.environ['GITHUB_REPOSITORY']}/releases?per_page=100"
    for attempt in range(3):
        try:
            pages = subprocess.check_output(["gh", "api", "--paginate", "--slurp", endpoint])
            return [release for page in json.loads(pages) for release in page]
        except subprocess.CalledProcessError:
            if attempt == 2:
                raise
            time.sleep(5 * (attempt + 1))


def missing_targets(day, releases):
    tags = set()
    for release in releases:
        if release["draft"] or release["prerelease"]:
            continue
        names = [a["name"] for a in release["assets"] if a["state"] == "uploaded" and a["size"] > 0]
        if all(any(fnmatchcase(n, pattern) for n in names) for pattern in REQUIRED_ASSETS):
            tags.add(release["tag_name"])
    return [
        {"CONFIG": config, "VARIANT": variant}
        for config, variant in TARGETS
        if not any(tag.startswith(f"{config}-VIKINGYFY-owrt-{variant}-{day}-") for tag in tags)
    ]


def main():
    day = datetime.now(ZoneInfo("Asia/Shanghai")).strftime("%y.%m.%d")
    manual = os.environ["GITHUB_EVENT_NAME"] == "workflow_dispatch"
    rows = missing_targets(day, [] if manual else list_releases())
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as out:
        print("matrix=" + json.dumps({"include": rows}, separators=(",", ":")), file=out)
        print("build=" + ("true" if rows else "false"), file=out)
    targets = ", ".join(f"{r['CONFIG']} ({r['VARIANT']})" for r in rows)
    reason = "手动选择完整矩阵" if manual else "当日待补固件"
    message = f"北京时间 {day} · {reason}：{targets or '无，三个版本均已发布'}。"
    print(message)
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as summary:
        print(message, file=summary)


if __name__ == "__main__":
    main()
