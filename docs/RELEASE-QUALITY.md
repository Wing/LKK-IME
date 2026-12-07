# Release security and performance acceptance

Complete this gate on the exact signed, notarized package intended for publication.
Record hardware, operating system, build commit, package SHA-256, commands,
test results and unresolved findings. Use synthetic data only; never collect
personal dictionaries, typed text, credentials or private application content.

## Security and privacy

- Inventory distributed executable code, dependencies, data and licenses; check for known dependency vulnerabilities and retained obsolete components.
- Review source paths for input collection, persistence, client focus, logging, callbacks, process execution, archive and configuration parsing, network access, and file permissions. Resolve material findings before release.
- Verify all nested signatures, entitlements, hardened runtime, notarization, installer signature, and Gatekeeper acceptance. Do not waive trust checks for public distribution.
- Inspect the updater's trusted origin, manifest validation, package integrity, user confirmation, and failure behavior using safe test fixtures. Verify a corrupted package is rejected.
- Confirm offline typing, Emoji and local tools; observe only network destination metadata in controlled tests. Explicit update and exchange-rate fetches are the allowed network paths. No input text, dictionaries, history, stats or diagnostics may be uploaded.
- Exercise invalid or oversized configuration imports using inert synthetic fixtures; confirm rejected imports leave prior state unchanged. Check privacy mode and local data preservation.
- Exercise local scheduled backup, archive size and integrity bounds, profile-specific retention, private file permissions, partial writes, user-confirmed restore and migration. Review cloud export consent separately; no live SQLite synchronization.
- Verify public security-reporting guidance and private vulnerability reporting availability. Publish a concise assessment and known limitations without disclosing user data.
- In a disposable clean system, exercise uninstall cancellation and authorization, exact bundle/receipt removal, rejection of symlinked or mismatched paths, user-data retention and reinstall. Verify other accounts/input sources and unrelated files remain unchanged. Isolated file tests alone do not establish full uninstall acceptance.

## Performance and resources

Compare the previous accepted version and release candidate on the same Mac,
with matching settings, input method and synthetic corpus. Report cold and
warm runs; repeat enough times to report median and p95 latency. Use Activity
Monitor, Instruments and local process metrics without recording keystrokes.

| Scenario | Measurements / acceptance |
|---|---|
| Idle after startup and after switching away | CPU baseline, RSS/physical footprint, wakeups; no sustained unnecessary work |
| Native and WebKit synthetic typing | Commit and candidate display latency, p50/p95, responsiveness; no lost keys or regression in ordinary input |
| Candidates, Emoji grid, search and pagination | Cold/warm display timing, repeated operations, peak RSS; no UI stalls or unbounded growth |
| Repeated open/close, cancel, app switches | Memory trend, retained windows, focus recovery; memory stabilizes after warm-up |
| Learning and imports | Bounded file growth, runtime and correctness with synthetic dictionaries |
| Background updates and currency | CPU, network frequency, cancellation and offline fallback; no background text transfer |
| Long typing session | CPU/energy, memory pressure and disk growth; no material regression |

Initial investigation triggers, not proven production thresholds: sustained idle
CPU above 1% on the test Mac, typical interactive p95 above 50 ms, repeated
operation memory growth that fails to stabilize, or a >20% relative regression
against the matched baseline. Investigate, profile, explain and retest before
acceptance. Set a realistic memory budget from measured baseline rather than an
arbitrary cross-machine RSS cap.

## Release decision

Security/privacy, package trust, critical input correctness and material
performance regressions are release blockers. Record passed and failed checks
separately; a development build or automated unit test is not proof of final
release acceptance. Do not publish until the required gates pass.
