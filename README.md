<p align="center"><img src="Resources/AppIcon-256.png" width="128" alt="MultiVolume icon"></p>

<h1 align="center">MultiVolume</h1>

macOS cannot change the volume of a **Multi-Output Device** (made in Audio MIDI Setup). The volume keys do nothing and the volume slider is greyed out.

MultiVolume is a small menu bar app that fixes this. When the default output is a multi-output device, it sets the volume of each device in it.

## Features

- Menu bar icon with two speakers and a level gauge.
- Volume slider and mute in the menu.
- Volume keys (up, down, mute) work again, with an on-screen volume bar.
- List of the devices in the multi-output device, with a note on the ones that have no settable volume.
- Opens at login (you can turn this off in the menu).
- When the output is not a multi-output device, MultiVolume does nothing and macOS handles the volume.

## Requirements

- macOS 13 or later.
- Xcode command line tools: `xcode-select --install`.

## Install

```sh
git clone https://github.com/voxdei/multi-volume.git
cd multi-volume
./install.sh
```

`install.sh` builds the app, copies it to `/Applications` and starts it.

To build only, run `./build.sh`. It makes `MultiVolume.app` in the repository folder.

## Tests

```sh
./test.sh
```

The tests run the volume logic against a fake audio device. They need no audio hardware.

## Code layout

| File | Role |
|---|---|
| `Sources/MultiOutputVolume.swift` | Volume rules: 16 steps, mute, level read from the loudest device. Talks to the hardware only through the `OutputAudio` protocol. |
| `Sources/CoreAudioOutput.swift` | `OutputAudio` adapter for CoreAudio. |
| `Sources/VolumeKeys.swift` | Volume-key event tap and the Accessibility permission. |
| `Sources/MenuBarController.swift` | Menu bar icon, menu and HUD wiring. |
| `Sources/VolumeHUD.swift` | On-screen volume bar. |
| `Sources/MultiSpeakerIcon.swift` | Menu bar icon drawing. |
| `Resources/AppIcon.icon` | App icon source (Icon Composer format). `./make-icon.sh` compiles it into `Resources/Assets.car` and `Resources/AppIcon.icns` (needs Xcode). |
| `Resources/*.lproj/Localizable.strings` | Interface text, English and French. |
| `Tests/main.swift` | Tests of `MultiOutputVolume`, with a fake `OutputAudio` adapter. |

## Accessibility permission

To catch the volume keys, MultiVolume needs the Accessibility permission. Allow it in System Settings › Privacy & Security › Accessibility.

The app is signed ad hoc. So each rebuild changes its signature, and macOS stops trusting the old permission. Symptom: the volume keys show the macOS volume bar, empty, and the volume does not change. Fix:

```sh
tccutil reset Accessibility com.kodosan.multivolume
```

Then restart MultiVolume and allow it again.

## Languages

English and French. The app uses French when French is in your preferred languages (System Settings › General › Language & Region), and English otherwise.

To add a language, add `Resources/<code>.lproj/Localizable.strings` and the code to `CFBundleLocalizations` in `build.sh`.

## License

MIT
