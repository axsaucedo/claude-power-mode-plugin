import AppKit
import QuartzCore

/// Window-based screen shake with flash effects using Core Animation.
class ScreenShake {
    private var windows: [OverlayWindow]
    private var config: PowerModeConfig.ShakeConfig
    private var isShaking = false

    init(windows: [OverlayWindow], config: PowerModeConfig.ShakeConfig) {
        self.windows = windows
        self.config = config
    }

    func updateWindows(_ windows: [OverlayWindow]) {
        self.windows = windows
    }

    func updateConfig(_ config: PowerModeConfig.ShakeConfig) {
        self.config = config
    }

    /// Trigger a screen shake with the given magnitude on the active window.
    func trigger(magnitude: Double) {
        guard !isShaking else { return }
        isShaking = true

        // Shake the active (main) screen window
        let targetWindows: [OverlayWindow]
        if let mainScreen = NSScreen.main,
           let idx = NSScreen.screens.firstIndex(of: mainScreen),
           idx < windows.count {
            targetWindows = [windows[idx]]
        } else if let first = windows.first {
            targetWindows = [first]
        } else {
            isShaking = false
            return
        }

        for window in targetWindows {
            shakeWindow(window, magnitude: magnitude)
        }

        // Bloom flash on impact
        if config.bloomFlash {
            for window in targetWindows {
                addFlash(to: window.rootLayer)
            }
        }
    }

    private func shakeWindow(_ window: OverlayWindow, magnitude: Double) {
        let originalFrame = window.frame
        let steps = 8
        let stepDuration = config.duration / Double(steps)
        let totalDuration = config.duration + stepDuration * 1.5

        // Generate shake offsets
        for i in 0..<steps {
            let dampFactor = pow(config.damping, Double(i))
            let offsetX = CGFloat.random(in: -1...1) * CGFloat(magnitude * dampFactor)
            let offsetY = CGFloat.random(in: -1...1) * CGFloat(magnitude * dampFactor)

            DispatchQueue.main.asyncAfter(deadline: .now() + stepDuration * Double(i)) {
                var frame = originalFrame
                frame.origin.x += offsetX
                frame.origin.y += offsetY
                window.setFrame(frame, display: false)
            }
        }

        // Return to original with slight overshoot
        DispatchQueue.main.asyncAfter(deadline: .now() + config.duration) {
            var frame = originalFrame
            frame.origin.x += CGFloat.random(in: -0.5...0.5)
            frame.origin.y += CGFloat.random(in: -0.5...0.5)
            window.setFrame(frame, display: false)
        }

        // Settle to original
        DispatchQueue.main.asyncAfter(deadline: .now() + totalDuration) { [weak self] in
            window.setFrame(originalFrame, display: false)
            self?.isShaking = false
        }
    }

    private func addFlash(to layer: CALayer) {
        let flash = CALayer()
        flash.frame = layer.bounds
        flash.backgroundColor = NSColor.white.withAlphaComponent(0.05).cgColor
        flash.zPosition = 200
        layer.addSublayer(flash)

        let fadeOut = CABasicAnimation(keyPath: "opacity")
        fadeOut.fromValue = 1.0
        fadeOut.toValue = 0.0
        fadeOut.duration = 0.15
        fadeOut.fillMode = .forwards
        fadeOut.isRemovedOnCompletion = false
        flash.add(fadeOut, forKey: "flash")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            flash.removeFromSuperlayer()
        }
    }
}
