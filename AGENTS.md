# MultiVolume

macOS menu bar app, Swift, no Xcode project: `swiftc` on `Sources/*.swift`.

- Build: `./build.sh`. Install and start: `./install.sh`.
- Interface text: English keys in `NSLocalizedString`, translations in `Resources/{en,fr}.lproj/Localizable.strings`. Add each new string to both files. Code and comments are in English.
- App icon: edit `Resources/AppIcon.icon`, then run `./make-icon.sh` and commit the compiled `Assets.car` and `AppIcon.icns`. A plain `.icns` alone gets shrunk into a grey tile on macOS 26+.
- Tests: `./test.sh`. Run them after each change to `Sources/MultiOutputVolume.swift`.
- Each rebuild changes the ad hoc signature, so macOS drops the Accessibility permission. After `./install.sh`, run `tccutil reset Accessibility com.kodosan.multivolume`, restart the app, and allow it again.

## Agent skills

### Issue tracker

Issues live in GitHub Issues on `voxdei/multi-volume`, through the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
