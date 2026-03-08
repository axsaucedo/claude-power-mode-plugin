import AppKit

/// A transparent, borderless, click-through, always-on-top window for rendering effects.
class OverlayWindow: NSWindow {
    /// The root CALayer that effects are added to.
    var rootLayer: CALayer { contentView!.layer! }

    init(frame: NSRect) {
        super.init(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .floating
        ignoresMouseEvents = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        isReleasedWhenClosed = false

        // Set up layer-backed content view
        let hostView = NSView(frame: NSRect(origin: .zero, size: frame.size))
        hostView.wantsLayer = true
        hostView.layer?.backgroundColor = CGColor.clear
        hostView.layer?.isOpaque = false

        contentView = hostView
        setFrame(frame, display: true)
    }
}
