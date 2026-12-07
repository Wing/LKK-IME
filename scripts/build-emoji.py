#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-3-Clause
"""Build the local Emoji catalog using only checksum-pinned Unicode data."""
import hashlib
import json
import pathlib
import re
import urllib.request
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parents[1]
LOCK = json.loads((ROOT / "Resources/emoji-sources.json").read_text())
DATA = ROOT / "build/emoji-data"


def fetch():
    DATA.mkdir(parents=True, exist_ok=True)
    for name, item in LOCK["files"].items():
        path = DATA / name
        if not path.exists() or hashlib.sha256(path.read_bytes()).hexdigest() != item["sha256"]:
            with urllib.request.urlopen(item["url"], timeout=60) as response:
                data = response.read(4 * 1024 * 1024 + 1)
            if hashlib.sha256(data).hexdigest() != item["sha256"]:
                raise ValueError("Unicode source checksum mismatch: " + name)
            path.write_bytes(data)


def annotations():
    result = {}
    for name in ("zh_Hant.xml", "zh_Hant-derived.xml"):
        for entry in ET.parse(DATA / name).iter("annotation"):
            key = entry.attrib.get("cp", "").replace("\ufe0f", "")
            text = (entry.text or "").strip()
            if not key or not text or text == "↑↑↑":
                continue
            value = result.setdefault(key, {"name": "", "keywords": []})
            if entry.attrib.get("type") == "tts":
                value["name"] = text
            else:
                value["keywords"].extend(t.strip() for t in text.split("|") if t.strip())
    return result


def build():
    fetch()
    ann = annotations()
    rows, group = [], ""
    source = (DATA / "emoji-test.txt").read_text()
    if not re.search(r"^# Version:\s*" + re.escape(LOCK["emoji_version"]) + r"\s*$", source, re.M):
        raise ValueError("Emoji source version does not match lock")
    for line in source.splitlines():
        if line.startswith("# group: "):
            group = line.split(": ", 1)[1]
        if "; fully-qualified" not in line or "#" not in line:
            continue
        codepoints, comment = line.split("#", 1)
        codepoints = codepoints.split(";")[0].strip()
        emoji = "".join(chr(int(cp, 16)) for cp in codepoints.split())
        match = re.search(r"\bE(\d+(?:\.\d+)?)\s+(.+)$", comment)
        if not match:
            continue
        english = match.group(2)
        a = ann.get(emoji.replace("\ufe0f", ""), {})
        name = a.get("name") or english
        keywords = list(dict.fromkeys([name, english, *a.get("keywords", [])]))
        # A skin-tone variation should also match the neutral gesture's keywords.
        base = re.sub(r"[\U0001f3fb-\U0001f3ff]", "", emoji.replace("\ufe0f", ""))
        if base != emoji.replace("\ufe0f", ""):
            neutral = ann.get(base, {})
            keywords = list(dict.fromkeys([*keywords, *([neutral["name"]] if neutral.get("name") else []), *neutral.get("keywords", [])]))
        # Familiar Traditional Chinese aliases for the colored heart family.
        if emoji in {"❤️","🩷","🧡","💛","💚","💙","🩵","💜","🤎","🖤","🩶","🤍"}:
            keywords = list(dict.fromkeys([*keywords,"愛心","心形"]))
        rows.append({"emoji": emoji, "name": name, "keywords": keywords,
                     "group": group, "version": match.group(1)})
    if len(rows) < 3000 or len({r["emoji"] for r in rows}) != len(rows):
        raise ValueError("Incomplete or duplicate Emoji catalog")
    (ROOT / "build/EmojiCatalog.json").write_text(json.dumps(rows, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"PASS: Emoji {LOCK['emoji_version']}, {len(rows)} fully-qualified sequences, pinned CLDR {LOCK['cldr_release']}")


if __name__ == "__main__":
    build()
