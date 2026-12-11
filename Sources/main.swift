// MultiVolume — volume global pour un « Périphérique de sortie multiple » macOS.
// Slider dans la barre des menus + touches volume du clavier (quand la sortie
// par défaut est une sortie multiple). Sinon, ne fait rien.

import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = MenuBarController(audio: CoreAudioOutput())
app.run()
