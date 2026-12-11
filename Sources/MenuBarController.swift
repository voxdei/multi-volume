import Cocoa
import ServiceManagement

/// Menu bar icon and menu, HUD on volume keys.
final class MenuBarController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let slider = NSSlider(value: 0.5, minValue: 0, maxValue: 1, target: nil, action: nil)
    private let sliderItem = NSMenuItem()
    private let hud = VolumeHUD()
    private var volume: MultiOutputVolume!
    private var keys: VolumeKeys!

    init(audio: OutputAudio) {
        super.init()
        slider.target = self
        slider.action = #selector(sliderMoved)
        slider.isContinuous = true
        slider.frame = NSRect(x: 18, y: 4, width: 220, height: 24)
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 256, height: 32))
        view.addSubview(slider)
        sliderItem.view = view
        menu.delegate = self
        statusItem.menu = menu

        volume = MultiOutputVolume(audio: audio) { [weak self] in self?.render($0) }
        keys = VolumeKeys { [weak self] in self?.press($0) ?? false }
        render(volume.state)
        registerLoginOnFirstLaunch()
    }

    private func press(_ key: VolumeKey) -> Bool {
        let result: VolumeState?
        switch key {
        case .up: result = volume.step(.up)
        case .down: result = volume.step(.down)
        case .mute: result = volume.toggleMute()
        }
        guard let state = result else { return false }
        render(state)
        hud.show(state)
        return true
    }

    private func render(_ state: VolumeState) {
        slider.floatValue = state.level
        statusItem.button?.image = multiSpeakerIcon(level: state.level, muted: state.muted)
        statusItem.button?.appearsDisabled = !state.output.isMulti
    }

    @objc private func sliderMoved() {
        if let state = volume.set(slider.floatValue) { render(state) }
    }

    @objc private func toggleMute() {
        if let state = volume.toggleMute() { render(state) }
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        let state = volume.state
        render(state)
        menu.removeAllItems()

        if state.output.isMulti {
            menu.addItem(disabled(state.output.name))
            menu.addItem(sliderItem)
            let mute = NSMenuItem(title: NSLocalizedString("Mute", comment: ""), action: #selector(toggleMute), keyEquivalent: "")
            mute.target = self
            mute.state = state.muted ? .on : .off
            menu.addItem(mute)
            menu.addItem(.separator())
            for device in state.output.devices {
                menu.addItem(disabled("   " + device.name + (device.hasVolume ? "" : NSLocalizedString(" — no settable volume", comment: ""))))
            }
        } else {
            menu.addItem(disabled(String(format: NSLocalizedString("Current output: %@", comment: ""), state.output.name)))
            menu.addItem(disabled(NSLocalizedString("Not a multi-output device — macOS handles the volume.", comment: "")))
        }

        menu.addItem(.separator())
        if !keys.isActive {
            let ax = NSMenuItem(title: NSLocalizedString("Allow volume keys…", comment: ""), action: #selector(openAccessibility), keyEquivalent: "")
            ax.target = self
            menu.addItem(ax)
        }
        let login = NSMenuItem(title: NSLocalizedString("Open at Login", comment: ""), action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(NSMenuItem(title: NSLocalizedString("Quit", comment: ""), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func disabled(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    @objc private func openAccessibility() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    // MARK: Open at login

    // First launch: turn on open at login (the menu can turn it off).
    private func registerLoginOnFirstLaunch() {
        let key = "didAutoRegisterLogin"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        try? SMAppService.mainApp.register()
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            NSSound.beep()
        }
    }
}
