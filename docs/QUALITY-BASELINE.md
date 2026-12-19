# Development quality baseline

This is a development-build baseline, not a final signed-release assessment.
The synthetic fixtures use no personal dictionaries or real input text.

## 0.5.1

The expanded synthetic corpus compares the 0.5.0 model and the 0.5.1 model
through the same standard Bopomofo composition path.

| Corpus | 0.5.0 top prediction | 0.5.1 top prediction |
| --- | ---: | ---: |
| Common phrases | 12/12 | 12/12 |
| Isolated homophones | 2/4 | 2/4 |
| Context phrases | 5/7 | 7/7 |
| Proper names | 4/4 | 4/4 |

The missing collocations were absent from the pinned source vocabulary.
A short curated list adds bounded weights for exact adjacent phrase
pairs. For example, `行使` favors `權利`, and `數學` favors `公式`.
Common phrases, context phrases and proper names now have automated
regression assertions. The isolated homophone score is descriptive because
either reading can be valid without context. The context suite includes cases
used during development, so it measures regressions on those cases rather
than accuracy on unseen text. Local learning and explicit candidate overrides
retain their existing precedence.

Quick phrase tests cover legacy text (including literal bracket prefixes),
tagged entry serialization, exact alias ordering, category matching, date
expansion and rejection of invalid fields. The search reads the saved
local list only. Its query and alias data do not enter the manifest or
reference-rate request paths. No live input, cloud sync or production trust
assessment is implied by these tests.

## 0.5.0

`scripts/build.sh` and isolated tests pass. The initial hand-authored corpus
contains 12 common Traditional Chinese phrases and drives the original Smart
Mandarin composition path with standard Bopomofo key sequences. Top prediction
matches 12/12. This is a regression floor, not an estimate of real-world accuracy;
extend the corpus with ambiguous readings, longer context, proper nouns and
licensed frequency data before changing ranking weights. Existing local learning
and override behavior remain unchanged.

On the development Mac, 50 warm synthetic Emoji keyword lookups measured
approximately 2.85 ms median and 2.97 ms p95. The standalone synthetic backup
archive/retention/SQLite snapshot test took about 0.03 seconds and 8.5 MiB peak
RSS; this is not the footprint of an actual personal vocabulary backup or the
running IME. Both the previous installed bundle and the candidate are about
37 MiB on disk. Final typing session, memory/energy, wakeup and background backup
profiling remains required.

Scoped backup review: the new local archive code performs no network requests,
uses bounded reads, private temporary directories and atomic 0600 writes,
checks archive digests, snapshots the SQLite database before automatic export,
and prunes only known automatic backup names in its separate directory. Tests
cover corruption, symlinks, manual backup preservation and schedule boundaries.
The digest is not encryption or authentication; restore remains explicit.
Refer to [release quality gates](RELEASE-QUALITY.md) for the final security and
performance acceptance scope.
