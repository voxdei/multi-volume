import Cocoa

enum VolumeKey {
    case up, down, mute
}

/// Touches volume du clavier, lues par un event tap (autorisation Accessibilité).
/// Demande l'autorisation une fois, puis réessaie toutes les 3 s jusqu'à l'obtenir.
/// Le handler reçoit chaque appui ; s'il renvoie true, l'appui et son relâchement
/// sont avalés, sinon macOS les reçoit.
final class VolumeKeys {
    private let handler: (VolumeKey) -> Bool
    private var tap: CFMachPort?
    private var promptedForAccess = false
    private var swallowed = Set<VolumeKey>()

    var isActive: Bool { tap != nil }

    init(handler: @escaping (VolumeKey) -> Bool) {
        self.handler = handler
        install()
    }

    private func install() {
        let callback: CGEventTapCallBack = { _, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let keys = Unmanaged<VolumeKeys>.fromOpaque(refcon).takeUnretainedValue()
            return keys.handle(type: type, event: event)
        }
        let mask = CGEventMask(1) << 14 // NSSystemDefined
        tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                eventsOfInterest: mask, callback: callback,
                                userInfo: Unmanaged.passUnretained(self).toOpaque())
        if let tap {
            let src = CFMachPortCreateRunLoopSource(nil, tap, 0)
            CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
            return
        }
        if !promptedForAccess {
            promptedForAccess = true
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            AXIsProcessTrustedWithOptions(opts)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in self?.install() }
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        guard type.rawValue == 14, let ns = NSEvent(cgEvent: event), ns.subtype.rawValue == 8,
              let key = volumeKey(code: (ns.data1 & 0xFFFF0000) >> 16) else {
            return Unmanaged.passUnretained(event)
        }
        let isDown = ((ns.data1 & 0xFF00) >> 8) == 0xA
        if isDown {
            guard handler(key) else { return Unmanaged.passUnretained(event) }
            swallowed.insert(key)
            return nil
        }
        return swallowed.remove(key) == nil ? Unmanaged.passUnretained(event) : nil
    }

    private func volumeKey(code: Int) -> VolumeKey? {
        switch code {
        case 0: return .up
        case 1: return .down
        case 7: return .mute
        default: return nil
        }
    }
}
