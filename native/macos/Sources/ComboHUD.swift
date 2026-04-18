import AppKit
import QuartzCore

/// Renders the combo counter HUD with animated effects using Core Animation.
class ComboHUD {
    private var layers: [CALayer]
    private var sceneSize: CGSize
    private var config: PowerModeConfig.ComboConfig

    private var containerLayers: [CALayer] = []
    private var backgroundLayers: [CAShapeLayer] = []
    private var streakTextLayers: [CATextLayer] = []
    private var comboTextLayers: [CATextLayer] = []
    private var maxTextLayers: [CATextLayer] = []
    private var progressBarLayers: [CAShapeLayer] = []
    private var exclamationTextLayers: [CATextLayer] = []

    private let hudWidth: CGFloat = 160
    private let hudHeight: CGFloat = 100
    private var currentLevel: Int = 0
    private var hideWorkItem: DispatchWorkItem?

    init(layers: [CALayer], sceneSize: CGSize, config: PowerModeConfig.ComboConfig) {
        self.layers = layers
        self.sceneSize = sceneSize
        self.config = config
        setupHUD()
    }

    func updateLayers(_ newLayers: [CALayer], sceneSize: CGSize) {
        // Remove old HUD layers
        for container in containerLayers {
            container.removeFromSuperlayer()
        }
        containerLayers.removeAll()
        backgroundLayers.removeAll()
        streakTextLayers.removeAll()
        comboTextLayers.removeAll()
        maxTextLayers.removeAll()
        progressBarLayers.removeAll()
        exclamationTextLayers.removeAll()

        self.layers = newLayers
        self.sceneSize = sceneSize
        setupHUD()
    }

    func updateConfig(_ config: PowerModeConfig.ComboConfig) {
        self.config = config
    }

    private func setupHUD() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        for parentLayer in layers {
            // Container
            let margin: CGFloat = 30
            let containerX = sceneSize.width - hudWidth - margin
            let containerY = sceneSize.height - hudHeight - margin

            let container = CALayer()
            container.frame = CGRect(x: containerX, y: containerY, width: hudWidth, height: hudHeight)
            container.opacity = 0 // Hidden initially
            container.zPosition = 100

            // Background with rounded corners
            let bg = CAShapeLayer()
            let bgRect = CGRect(x: 0, y: 0, width: hudWidth, height: hudHeight)
            bg.path = CGPath(roundedRect: bgRect, cornerWidth: 12, cornerHeight: 12, transform: nil)
            bg.fillColor = NSColor(red: 0, green: 0, blue: 0, alpha: 0.6).cgColor
            bg.strokeColor = NSColor(red: 0, green: 1, blue: 1, alpha: 0.4).cgColor
            bg.lineWidth = 1.5
            container.addSublayer(bg)
            backgroundLayers.append(bg)

            // "COMBO" label
            let comboText = CATextLayer()
            comboText.string = "COMBO"
            comboText.fontSize = 10
            comboText.font = NSFont(name: "Menlo", size: 10)
            comboText.foregroundColor = NSColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1).cgColor
            comboText.alignmentMode = .center
            comboText.contentsScale = NSScreen.main?.backingScaleFactor ?? 2.0
            comboText.frame = CGRect(x: 0, y: hudHeight - 22, width: hudWidth, height: 14)
            container.addSublayer(comboText)
            comboTextLayers.append(comboText)

            // Streak number
            let streakText = CATextLayer()
            streakText.string = "0"
            streakText.fontSize = 32
            streakText.font = NSFont(name: "Menlo-Bold", size: 32)
            streakText.foregroundColor = NSColor(red: 0, green: 1, blue: 0.5, alpha: 1).cgColor
            streakText.alignmentMode = .center
            streakText.contentsScale = NSScreen.main?.backingScaleFactor ?? 2.0
            streakText.frame = CGRect(x: 0, y: hudHeight / 2 - 20, width: hudWidth, height: 40)
            container.addSublayer(streakText)
            streakTextLayers.append(streakText)

            // Max streak
            let maxText = CATextLayer()
            maxText.string = ""
            maxText.fontSize = 9
            maxText.font = NSFont(name: "Menlo", size: 9)
            maxText.foregroundColor = NSColor(red: 0.4, green: 0.4, blue: 0.4, alpha: 1).cgColor
            maxText.alignmentMode = .center
            maxText.contentsScale = NSScreen.main?.backingScaleFactor ?? 2.0
            maxText.frame = CGRect(x: 0, y: 18, width: hudWidth, height: 12)
            container.addSublayer(maxText)
            maxTextLayers.append(maxText)

            // Progress bar
            let progressBar = CAShapeLayer()
            progressBar.frame = CGRect(x: 15, y: 8, width: hudWidth - 30, height: 4)
            progressBar.fillColor = levelColor(0).cgColor
            progressBar.strokeColor = CGColor.clear
            container.addSublayer(progressBar)
            progressBarLayers.append(progressBar)

            // Exclamation label
            let excText = CATextLayer()
            excText.fontSize = 14
            excText.font = NSFont(name: "Menlo-Bold", size: 14)
            excText.foregroundColor = NSColor.white.cgColor
            excText.alignmentMode = .center
            excText.contentsScale = NSScreen.main?.backingScaleFactor ?? 2.0
            excText.frame = CGRect(x: 0, y: hudHeight + 5, width: hudWidth, height: 20)
            excText.opacity = 0
            container.addSublayer(excText)
            exclamationTextLayers.append(excText)

            parentLayer.addSublayer(container)
            containerLayers.append(container)
        }

        CATransaction.commit()
    }

    func updateStreak(_ streak: Int) {
        NSLog("ComboHUD: updateStreak(%d), containers=%d", streak, containerLayers.count)

        // Cancel any pending delayed hide from a previous reset
        hideWorkItem?.cancel()
        hideWorkItem = nil

        guard streak > 0 else { return }

        // Fade in if hidden
        let presentationOpacity = containerLayers.first?.presentation()?.opacity
            ?? containerLayers.first?.opacity ?? 0
        NSLog("ComboHUD: presentationOpacity=%.2f", presentationOpacity)
        if presentationOpacity < 0.5 {
            animateContainerOpacity(to: 1.0, duration: 0.2)
        }

        for streakText in streakTextLayers {
            streakText.string = "\(streak)"
        }

        // Scale pop animation
        if config.scalePop {
            for streakText in streakTextLayers {
                streakText.removeAllAnimations()

                let scaleUp = CABasicAnimation(keyPath: "transform.scale")
                scaleUp.fromValue = 1.0
                scaleUp.toValue = 1.3
                scaleUp.duration = 0.06

                let scaleDown = CABasicAnimation(keyPath: "transform.scale")
                scaleDown.fromValue = 1.3
                scaleDown.toValue = 1.0
                scaleDown.duration = 0.12
                scaleDown.beginTime = 0.06

                let group = CAAnimationGroup()
                group.animations = [scaleUp, scaleDown]
                group.duration = 0.18
                streakText.add(group, forKey: "scalePop")
            }
        }

        updateProgressBar(fraction: 1.0)
    }

    func updateLevel(_ level: Int) {
        currentLevel = level

        let color = levelColor(level)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for streakText in streakTextLayers {
            streakText.foregroundColor = color.cgColor
        }
        for bg in backgroundLayers {
            bg.strokeColor = color.withAlphaComponent(0.5).cgColor
        }
        CATransaction.commit()

        // Screen flash on level up
        for parentLayer in layers {
            let flash = CALayer()
            flash.frame = parentLayer.bounds
            flash.backgroundColor = color.withAlphaComponent(0.15).cgColor
            flash.zPosition = 50
            parentLayer.addSublayer(flash)

            let fadeOut = CABasicAnimation(keyPath: "opacity")
            fadeOut.fromValue = 1.0
            fadeOut.toValue = 0.0
            fadeOut.duration = 0.3
            fadeOut.fillMode = .forwards
            fadeOut.isRemovedOnCompletion = false
            flash.add(fadeOut, forKey: "fadeOut")

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                flash.removeFromSuperlayer()
            }
        }
    }

    func showExclamation(_ text: String) {
        for excText in exclamationTextLayers {
            excText.string = text
            excText.foregroundColor = levelColor(currentLevel).cgColor

            excText.removeAllAnimations()

            // Fade in + scale
            let fadeIn = CABasicAnimation(keyPath: "opacity")
            fadeIn.fromValue = 0.0
            fadeIn.toValue = 1.0
            fadeIn.duration = 0.1

            let scaleUp = CABasicAnimation(keyPath: "transform.scale")
            scaleUp.fromValue = 0.5
            scaleUp.toValue = 1.2
            scaleUp.duration = 0.15

            let showGroup = CAAnimationGroup()
            showGroup.animations = [fadeIn, scaleUp]
            showGroup.duration = 0.15
            showGroup.fillMode = .forwards
            showGroup.isRemovedOnCompletion = false
            excText.add(showGroup, forKey: "show")

            // Fade out + float up after delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                let fadeOut = CABasicAnimation(keyPath: "opacity")
                fadeOut.fromValue = 1.0
                fadeOut.toValue = 0.0
                fadeOut.duration = 0.4
                fadeOut.fillMode = .forwards
                fadeOut.isRemovedOnCompletion = false
                excText.add(fadeOut, forKey: "fadeOut")
            }
        }
    }

    func reset() {
        NSLog("ComboHUD: reset() called, will hide after %.1fs", config.comboBoxDisappearSeconds)
        for streakText in streakTextLayers {
            streakText.string = "0"
        }
        currentLevel = 0

        // Cancel any existing pending hide
        hideWorkItem?.cancel()

        // Schedule delayed fade-out so the HUD lingers after combo ends
        let disappearSeconds = config.comboBoxDisappearSeconds
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            NSLog("ComboHUD: disappear timer fired after %.1fs, fading out", disappearSeconds)
            // Clear stale animations before hiding
            for container in self.containerLayers {
                container.removeAnimation(forKey: "opacity")
            }
            self.animateContainerOpacity(to: 0, duration: 0.5)
            self.hideWorkItem = nil
        }
        hideWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + disappearSeconds, execute: workItem)
    }

    func updateProgressBar(fraction: Double) {
        let barWidth: CGFloat = hudWidth - 30
        let barHeight: CGFloat = 4
        let filledWidth = barWidth * CGFloat(fraction)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for progressBar in progressBarLayers {
            let path = CGMutablePath()
            path.addRoundedRect(
                in: CGRect(x: 0, y: 0, width: filledWidth, height: barHeight),
                cornerWidth: 2, cornerHeight: 2
            )
            progressBar.path = path
            progressBar.fillColor = levelColor(currentLevel).withAlphaComponent(0.6).cgColor
        }
        CATransaction.commit()
    }

    private func animateContainerOpacity(to opacity: Float, duration: CFTimeInterval) {
        NSLog("ComboHUD: animateContainerOpacity(to: %.1f, duration: %.2f)", opacity, duration)
        for container in containerLayers {
            // Use presentation value for smooth mid-animation transitions
            let currentOpacity = container.presentation()?.opacity ?? container.opacity
            container.removeAnimation(forKey: "opacity")

            let anim = CABasicAnimation(keyPath: "opacity")
            anim.fromValue = currentOpacity
            anim.toValue = opacity
            anim.duration = duration
            anim.fillMode = .forwards
            anim.isRemovedOnCompletion = false
            container.add(anim, forKey: "opacity")
            container.opacity = opacity
        }
    }

    private func levelColor(_ level: Int) -> NSColor {
        let colors = config.levelColors
        let idx = min(level, colors.count - 1)
        guard idx >= 0, idx < colors.count else {
            return NSColor(red: 0, green: 1, blue: 0.5, alpha: 1)
        }
        let c = colors[idx]
        return NSColor(red: CGFloat(c[0]), green: CGFloat(c[1]), blue: CGFloat(c[2]), alpha: CGFloat(c[3]))
    }
}
