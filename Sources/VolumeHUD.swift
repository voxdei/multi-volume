import Cocoa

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

    func show(_ state: VolumeState) {
        icon.image = NSImage(systemSymbolName: "hifispeaker.2.fill", accessibilityDescription: "Volume")
        label.stringValue = state.output.name
        let w = bar.bounds.width * CGFloat(state.muted ? 0 : state.level)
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
