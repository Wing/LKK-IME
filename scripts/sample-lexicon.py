# SPDX-License-Identifier: BSD-3-Clause
"""Reproducible composition coverage from the pinned public lexicon."""
from pathlib import Path

folder = Path(__file__).resolve().parents[1] / "build/data"
counts = {}
for line in (folder / "phrase.occ").read_text().splitlines():
    fields = line.split()
    if len(fields) >= 2 and fields[1].isdigit():
        counts[fields[0]] = int(fields[1])

groups = {2: [], 3: [], 4: []}
for line in (folder / "BPMFMappings.txt").read_text().splitlines():
    fields = line.split()
    if not fields:
        continue
    word = fields[0]
    if len(word) in groups and len(fields) == len(word) + 1 and word in counts:
        groups[len(word)].append((-counts[word], word, line))
for length, size in [(2, 250), (3, 150), (4, 100)]:
    for _, _, line in sorted(groups[length])[:size]:
        print(line)
