// MultiVolume: global volume for a macOS Multi-Output Device.
// Menu bar slider + keyboard volume keys (when the default output is a
// multi-output device). Otherwise, does nothing.

import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = MenuBarController(audio: CoreAudioOutput())
app.run()
