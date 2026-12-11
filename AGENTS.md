# MultiVolume

macOS menu bar app, Swift, no Xcode project: `swiftc` on `Sources/*.swift`.

- Build: `./build.sh`. Install and start: `./install.sh`.
- Tests: `./test.sh`. Run them after each change to `Sources/MultiOutputVolume.swift`.
- Each rebuild changes the ad hoc signature, so macOS drops the Accessibility permission. After `./install.sh`, run `tccutil reset Accessibility com.kodosan.multivolume`, restart the app, and allow it again.

## Agent skills

### Issue tracker

Issues live in GitHub Issues on `voxdei/multi-volume`, through the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
