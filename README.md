# MultiVolume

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

## Accessibility permission

To catch the volume keys, MultiVolume needs the Accessibility permission. Allow it in System Settings › Privacy & Security › Accessibility.

The app is signed ad hoc. So each rebuild changes its signature, and macOS stops trusting the old permission. Symptom: the volume keys show the macOS volume bar, empty, and the volume does not change. Fix:

```sh
tccutil reset Accessibility com.kodosan.multivolume
```

Then restart MultiVolume and allow it again.

## Note

The app interface is in French.

## License

MIT
