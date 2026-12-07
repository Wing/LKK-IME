#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-3-Clause
"""Prepare an explicit, reviewable Unicode/CLDR source lock; never modify it automatically."""
import argparse
import hashlib
import json
import pathlib
import re
import urllib.request
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parents[1]
MAX_BYTES = 4 * 1024 * 1024


def download(url):
    with urllib.request.urlopen(url, timeout=45) as response:
        data = response.read(MAX_BYTES + 1)
    if len(data) > MAX_BYTES:
        raise ValueError("Source exceeds size limit")
    return data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emoji-version", required=True)
    parser.add_argument("--cldr-release", required=True)
    parser.add_argument("--output", required=True, type=pathlib.Path)
    args = parser.parse_args()
    if not re.fullmatch(r"\d+\.\d+", args.emoji_version) or not re.fullmatch(r"\d+(?:\.\d+)?", args.cldr_release):
        parser.error("Use stable numeric release versions")
    tag = "release-" + args.cldr_release.replace(".", "-")
    base = "https://raw.githubusercontent.com/unicode-org/cldr/" + tag + "/common/"
    urls = {
        "emoji-test.txt": f"https://www.unicode.org/Public/{args.emoji_version}.0/emoji/emoji-test.txt",
        "zh_Hant.xml": base + "annotations/zh_Hant.xml",
        "zh_Hant-derived.xml": base + "annotationsDerived/zh_Hant.xml",
        "Unicode-3.0.txt": "https://www.unicode.org/license.txt",
    }
    files = {}
    for name, url in urls.items():
        content = download(url)
        if name == "emoji-test.txt":
            decoded = content.decode("utf-8")
            if not re.search(r"^# Version:\s*" + re.escape(args.emoji_version) + r"\s*$", decoded, re.M):
                raise ValueError("Unexpected Unicode Emoji source version")
            count = decoded.count("; fully-qualified")
            if count < 3000:
                raise ValueError("Incomplete Emoji source")
            print(f"{count} fully-qualified sequences")
        elif name.endswith(".xml"):
            root = ET.fromstring(content)
            if next(root.iter("annotation"), None) is None:
                raise ValueError("Missing CLDR annotations")
        elif content != (ROOT / "Licenses/Unicode-3.0.txt").read_bytes():
            raise ValueError("Unicode license changed; manual license review required")
        files[name] = {"url": url, "sha256": hashlib.sha256(content).hexdigest()}
    candidate = {"emoji_version": args.emoji_version, "cldr_release": args.cldr_release,
                 "license": "Unicode-3.0", "files": files}
    if args.output.resolve() == (ROOT / "Resources/emoji-sources.json").resolve():
        raise ValueError("Write a separate candidate lock; review before replacing the tracked lock")
    with args.output.open("x", encoding="utf-8") as output:
        json.dump(candidate, output, indent=2)
        output.write("\n")
    print(f"Candidate lock: {args.output}")


if __name__ == "__main__":
    main()
