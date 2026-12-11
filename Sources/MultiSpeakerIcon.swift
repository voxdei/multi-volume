import Cocoa

// MARK: - Menu bar icon: two speakers + vertical volume gauge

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
            // Slash, with a cleared outline so it stays legible.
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

        // Gauge: pale track, fill proportional to the volume.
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
    img.accessibilityDescription = NSLocalizedString("Multi-output volume", comment: "")
    return img
}
