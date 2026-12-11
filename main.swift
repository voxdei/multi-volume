// MultiVolume — volume global pour un « Périphérique de sortie multiple » macOS.
// Slider dans la barre des menus + touches volume du clavier (quand la sortie
// par défaut est une sortie multiple). Sinon, ne fait rien.

import Cocoa
import CoreAudio
import ServiceManagement

// MARK: - CoreAudio helpers

let kMain: AudioObjectPropertyElement = 0

func address(_ sel: AudioObjectPropertySelector,
             _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal,
             _ element: AudioObjectPropertyElement = kMain) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(mSelector: sel, mScope: scope, mElement: element)
}

func defaultOutputDevice() -> AudioObjectID {
    var addr = address(kAudioHardwarePropertyDefaultOutputDevice)
    var id = AudioObjectID(0)
    var size = UInt32(MemoryLayout<AudioObjectID>.size)
    AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &id)
    return id
}

func deviceName(_ id: AudioObjectID) -> String {
    var addr = address(kAudioObjectPropertyName)
    var name: Unmanaged<CFString>?
    var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &name) == noErr, let n = name else {
        return "Appareil \(id)"
    }
    return n.takeRetainedValue() as String
}

func isMultiOutput(_ id: AudioObjectID) -> Bool {
    guard id != 0 else { return false }
    var addr = address(kAudioDevicePropertyTransportType)
    var t: UInt32 = 0
    var size = UInt32(MemoryLayout<UInt32>.size)
    AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &t)
    return t == UInt32(kAudioDeviceTransportTypeAggregate)
}

func subDevices(_ id: AudioObjectID) -> [AudioObjectID] {
    var addr = address(kAudioAggregateDevicePropertyActiveSubDeviceList)
    var size: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(id, &addr, 0, nil, &size) == noErr, size > 0 else { return [] }
    var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
    guard AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &ids) == noErr else { return [] }
    return ids
}

func isSettable(_ id: AudioObjectID, _ sel: AudioObjectPropertySelector, _ el: AudioObjectPropertyElement) -> Bool {
    var addr = address(sel, kAudioObjectPropertyScopeOutput, el)
    guard AudioObjectHasProperty(id, &addr) else { return false }
    var settable: DarwinBoolean = false
    return AudioObjectIsPropertySettable(id, &addr, &settable) == noErr && settable.boolValue
}

/// Canaux sur lesquels on peut régler le volume : le canal principal s'il existe,
/// sinon les canaux stéréo préférés (gauche/droite).
func volumeElements(_ id: AudioObjectID) -> [AudioObjectPropertyElement] {
    if isSettable(id, kAudioDevicePropertyVolumeScalar, kMain) { return [kMain] }
    var addr = address(kAudioDevicePropertyPreferredChannelsForStereo, kAudioObjectPropertyScopeOutput)
    var chans: [UInt32] = [1, 2]
    var size = UInt32(MemoryLayout<UInt32>.size * 2)
    AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &chans)
    return chans.filter { isSettable(id, kAudioDevicePropertyVolumeScalar, $0) }
}

func getVolume(_ id: AudioObjectID) -> Float? {
    let els = volumeElements(id)
    guard !els.isEmpty else { return nil }
    var total: Float32 = 0
    for el in els {
        var addr = address(kAudioDevicePropertyVolumeScalar, kAudioObjectPropertyScopeOutput, el)
        var v: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &v)
        total += v
    }
    return total / Float32(els.count)
}

func setVolume(_ id: AudioObjectID, _ value: Float) {
    for el in volumeElements(id) {
        var addr = address(kAudioDevicePropertyVolumeScalar, kAudioObjectPropertyScopeOutput, el)
        var v = Float32(value)
        AudioObjectSetPropertyData(id, &addr, 0, nil, UInt32(MemoryLayout<Float32>.size), &v)
    }
}

// MARK: - HUD (remplace la bulle macOS, absente pour une sortie multiple)

final class VolumeHUD {
    private let panel: NSPanel
    private let icon = NSImageView()
    private let label = NSTextField(labelWithString: "")
    private let bar = NSView()
    private let fill = NSView()
    private var hide: DispatchWorkItem?
    private let size = NSSize(width: 300, height: 64)

    init() {
        panel = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]

        let bg = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
        bg.material = .hudWindow
        bg.blendingMode = .behindWindow
        bg.state = .active
        bg.wantsLayer = true
        bg.layer?.cornerRadius = 18
        bg.layer?.masksToBounds = true
        panel.contentView = bg

        icon.frame = NSRect(x: 16, y: 18, width: 28, height: 28)
        icon.contentTintColor = .labelColor
        icon.symbolConfiguration = .init(pointSize: 18, weight: .medium)
        bg.addSubview(icon)

        label.frame = NSRect(x: 56, y: 36, width: size.width - 72, height: 16)
        label.font = .systemFont(ofSize: 12, weight: .semibold)
        label.textColor = .secondaryLabelColor
        label.lineBreakMode = .byTruncatingTail
        bg.addSubview(label)

        bar.frame = NSRect(x: 56, y: 16, width: size.width - 72, height: 8)
        bar.wantsLayer = true
        bar.layer?.cornerRadius = 4
        bar.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.15).cgColor
        bg.addSubview(bar)

        fill.wantsLayer = true
        fill.layer?.cornerRadius = 4
        fill.layer?.backgroundColor = NSColor.labelColor.cgColor
        bar.addSubview(fill)
    }

    func show(level: Float, muted: Bool, title: String) {
        icon.image = NSImage(systemSymbolName: "hifispeaker.2.fill", accessibilityDescription: "Volume")
        label.stringValue = title
        let w = bar.bounds.width * CGFloat(muted ? 0 : level)
        fill.frame = NSRect(x: 0, y: 0, width: w, height: bar.bounds.height)

        // Écran sous la souris, en haut à droite sous la barre des menus.
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        if let vf = screen?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: vf.maxX - size.width - 12, y: vf.maxY - size.height - 12))
        }

        hide?.cancel()
        panel.alphaValue = 1
        panel.orderFrontRegardless()
        let work = DispatchWorkItem { [weak self] in
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.3
                self?.panel.animator().alphaValue = 0
            }, completionHandler: { [weak self] in
                if self?.panel.alphaValue == 0 { self?.panel.orderOut(nil) }
            })
        }
        hide = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: work)
    }
}

// MARK: - Icône barre des menus : deux enceintes + jauge verticale du volume

func multiSpeakerIcon(level: Float, muted: Bool) -> NSImage {
    let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .medium)
    let speakers = NSImage(systemSymbolName: "hifispeaker.2.fill", accessibilityDescription: nil)?
        .withSymbolConfiguration(config)
    let ss = speakers?.size ?? NSSize(width: 18, height: 16)
    let size = NSSize(width: ss.width + 6, height: 18)

    let img = NSImage(size: size, flipped: false) { _ in
        let sy = (size.height - ss.height) / 2
        speakers?.draw(in: NSRect(x: 0, y: sy, width: ss.width, height: ss.height))

        if muted {
            // Barre oblique, détourée par un trait effacé pour rester lisible.
            let slash = NSBezierPath()
            slash.move(to: NSPoint(x: 1, y: size.height - 2))
            slash.line(to: NSPoint(x: ss.width - 1, y: 2))
            slash.lineCapStyle = .round
            NSGraphicsContext.current?.compositingOperation = .clear
            slash.lineWidth = 4.5
            slash.stroke()
            NSGraphicsContext.current?.compositingOperation = .sourceOver
            NSColor.black.setStroke()
            slash.lineWidth = 1.5
            slash.stroke()
        }

        // Jauge : fond pâle, remplissage proportionnel au volume.
        let track = NSRect(x: ss.width + 3, y: 2, width: 3, height: size.height - 4)
        NSColor.black.withAlphaComponent(0.3).setFill()
        NSBezierPath(roundedRect: track, xRadius: 1.5, yRadius: 1.5).fill()
        let h = track.height * CGFloat(muted ? 0 : level)
        if h > 0 {
            NSColor.black.setFill()
            NSBezierPath(roundedRect: NSRect(x: track.minX, y: track.minY, width: track.width, height: h),
                         xRadius: 1.5, yRadius: 1.5).fill()
        }
        return true
    }
    img.isTemplate = true
    img.accessibilityDescription = "Volume sortie multiple"
    return img
}

// MARK: - App

final class VolumeController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let slider = NSSlider(value: 0.5, minValue: 0, maxValue: 1, target: nil, action: nil)
    private let sliderItem = NSMenuItem()
    private var level: Float = 0.5
    private var muted = false
    private var tap: CFMachPort?
    private var promptedForAccess = false
    private let hud = VolumeHUD()
    private let steps: Float = 16

    var outputIsMulti: Bool { isMultiOutput(defaultOutputDevice()) }

    func start() {
        slider.target = self
        slider.action = #selector(sliderMoved)
        slider.isContinuous = true
        slider.frame = NSRect(x: 18, y: 4, width: 220, height: 24)
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 256, height: 32))
        view.addSubview(slider)
        sliderItem.view = view

        menu.delegate = self
        statusItem.menu = menu

        syncFromDevices()
        var addr = address(kAudioHardwarePropertyDefaultOutputDevice)
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &addr, DispatchQueue.main) { [weak self] _, _ in
            self?.syncFromDevices()
        }
        installKeyTap()

        // Premier lancement : active l'ouverture au démarrage (désactivable dans le menu).
        let key = "didAutoRegisterLogin"
        if !UserDefaults.standard.bool(forKey: key) {
            UserDefaults.standard.set(true, forKey: key)
            try? SMAppService.mainApp.register()
        }
    }

    // Appareils réels de la sortie multiple qui ont un volume réglable.
    private func targets() -> [AudioObjectID] {
        let dev = defaultOutputDevice()
        guard isMultiOutput(dev) else { return [] }
        return subDevices(dev).filter { !volumeElements($0).isEmpty }
    }

    private func syncFromDevices() {
        if !muted, let m = targets().compactMap({ getVolume($0) }).max() { level = m }
        slider.floatValue = level
        refreshIcon()
    }

    private func apply(feedback: Bool) {
        let v = muted ? 0 : level
        for d in targets() { setVolume(d, v) }
        slider.floatValue = level
        refreshIcon()
        if feedback { flashLevel() }
    }

    private func handleKey(_ code: Int) {
        switch code {
        case 0: muted = false; level = min(steps, (level * steps).rounded() + 1) / steps
        case 1: muted = false; level = max(0, (level * steps).rounded() - 1) / steps
        case 7: muted.toggle()
        default: return
        }
        apply(feedback: true)
    }

    @objc private func sliderMoved() {
        muted = false
        level = slider.floatValue
        apply(feedback: false)
    }

    @objc private func toggleMute() {
        muted.toggle()
        apply(feedback: false)
    }

    // MARK: Icône

    private func refreshIcon() {
        statusItem.button?.image = multiSpeakerIcon(level: level, muted: muted)
        statusItem.button?.appearsDisabled = !outputIsMulti
    }

    private func flashLevel() {
        hud.show(level: level, muted: muted, title: deviceName(defaultOutputDevice()))
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        syncFromDevices()
        menu.removeAllItems()
        let dev = defaultOutputDevice()

        if isMultiOutput(dev) {
            menu.addItem(disabled(deviceName(dev)))
            slider.isEnabled = true
            menu.addItem(sliderItem)
            let mute = NSMenuItem(title: "Muet", action: #selector(toggleMute), keyEquivalent: "")
            mute.target = self
            mute.state = muted ? .on : .off
            menu.addItem(mute)
            menu.addItem(.separator())
            for sub in subDevices(dev) {
                let ok = !volumeElements(sub).isEmpty
                menu.addItem(disabled("   " + deviceName(sub) + (ok ? "" : " — volume non réglable")))
            }
        } else {
            menu.addItem(disabled("Sortie actuelle : \(deviceName(dev))"))
            menu.addItem(disabled("Pas une sortie multiple — macOS gère le volume."))
        }

        menu.addItem(.separator())
        if tap == nil {
            let ax = NSMenuItem(title: "Autoriser les touches de volume…", action: #selector(openAccessibility), keyEquivalent: "")
            ax.target = self
            menu.addItem(ax)
        }
        let login = NSMenuItem(title: "Ouvrir au démarrage", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(NSMenuItem(title: "Quitter", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func disabled(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    @objc private func openAccessibility() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    @objc private func toggleLogin() {
        let s = SMAppService.mainApp
        do {
            if s.status == .enabled { try s.unregister() } else { try s.register() }
        } catch {
            NSSound.beep()
        }
    }

    // MARK: Touches volume (event tap, nécessite l'autorisation Accessibilité)

    private func installKeyTap() {
        let callback: CGEventTapCallBack = { _, type, event, refcon in
            guard let refcon = refcon else { return Unmanaged.passUnretained(event) }
            let c = Unmanaged<VolumeController>.fromOpaque(refcon).takeUnretainedValue()
            return c.handle(type: type, event: event)
        }
        let mask = CGEventMask(1) << 14 // NSSystemDefined
        tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                eventsOfInterest: mask, callback: callback,
                                userInfo: Unmanaged.passUnretained(self).toOpaque())
        if let tap = tap {
            let src = CFMachPortCreateRunLoopSource(nil, tap, 0)
            CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
        } else {
            if !promptedForAccess {
                promptedForAccess = true
                let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
                AXIsProcessTrustedWithOptions(opts)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in self?.installKeyTap() }
        }
    }

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        guard type.rawValue == 14, let ns = NSEvent(cgEvent: event), ns.subtype.rawValue == 8 else {
            return Unmanaged.passUnretained(event)
        }
        let code = (ns.data1 & 0xFFFF0000) >> 16      // 0 = vol+, 1 = vol-, 7 = muet
        guard code == 0 || code == 1 || code == 7, outputIsMulti else {
            return Unmanaged.passUnretained(event)      // laisse macOS gérer
        }
        let isDown = ((ns.data1 & 0xFF00) >> 8) == 0xA
        if isDown { handleKey(code) }
        return nil                                      // on avale l'événement
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = VolumeController()
controller.start()
app.run()
