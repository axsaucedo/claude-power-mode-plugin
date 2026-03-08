import AppKit
import QuartzCore

/// Manages particle emitters: spawning bursts, pooling, lifecycle management.
class ParticleEngine {
    private var layers: [CALayer]
    private var config: PowerModeConfig
    private var currentPreset: ParticlePreset = .rightburst
    private var activeEmitterCount = 0
    private let maxActiveEmitters = 40

    var activeCount: Int { activeEmitterCount }

    init(layers: [CALayer], config: PowerModeConfig) {
        self.layers = layers
        self.config = config
        if let preset = ParticlePreset(rawValue: config.particles.preset) {
            currentPreset = preset
        }
    }

    func updateLayers(_ newLayers: [CALayer]) {
        self.layers = newLayers
    }

    func updateConfig(_ config: PowerModeConfig) {
        self.config = config
        if let preset = ParticlePreset(rawValue: config.particles.preset) {
            currentPreset = preset
        }
    }

    func setPreset(_ presetName: String) {
        if let preset = ParticlePreset(rawValue: presetName) {
            currentPreset = preset
        }
    }

    /// Spawn a burst of particles at the given position on the active screen.
    func burst(at position: CGPoint, intensity: Double = 1.0) {
        guard activeEmitterCount < maxActiveEmitters else { return }
        guard let layer = activeLayer() else { return }

        let emitterLayer = CAEmitterLayer()
        let cell = createEmitterCell(for: currentPreset, intensity: intensity)

        emitterLayer.emitterPosition = position
        emitterLayer.emitterSize = CGSize(width: 1, height: 1)
        emitterLayer.emitterShape = .point
        emitterLayer.renderMode = .unordered
        emitterLayer.emitterCells = [cell]

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.addSublayer(emitterLayer)
        CATransaction.commit()

        activeEmitterCount += 1

        // Stop emission after a burst, then remove after particles die
        let lifetime = Double(cell.lifetime + cell.lifetimeRange) + 0.5
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            emitterLayer.birthRate = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + lifetime) { [weak self] in
            emitterLayer.removeFromSuperlayer()
            self?.activeEmitterCount -= 1
        }
    }

    /// Spawn a shockwave effect (expanding ring).
    func shockwave(at position: CGPoint) {
        guard let layer = activeLayer() else { return }

        let ring = CAShapeLayer()
        let startRadius: CGFloat = 5
        let endRadius: CGFloat = 200
        let startPath = CGPath(ellipseIn: CGRect(
            x: position.x - startRadius, y: position.y - startRadius,
            width: startRadius * 2, height: startRadius * 2
        ), transform: nil)
        let endPath = CGPath(ellipseIn: CGRect(
            x: position.x - endRadius, y: position.y - endRadius,
            width: endRadius * 2, height: endRadius * 2
        ), transform: nil)

        ring.path = startPath
        ring.strokeColor = NSColor(red: 0, green: 1, blue: 1, alpha: 1).cgColor
        ring.fillColor = CGColor.clear
        ring.lineWidth = 3
        ring.shadowColor = NSColor(red: 0, green: 1, blue: 1, alpha: 1).cgColor
        ring.shadowRadius = 8
        ring.shadowOpacity = 1
        ring.shadowOffset = .zero

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.addSublayer(ring)
        CATransaction.commit()

        // Animate expansion
        let pathAnim = CABasicAnimation(keyPath: "path")
        pathAnim.fromValue = startPath
        pathAnim.toValue = endPath
        pathAnim.duration = 0.6
        pathAnim.timingFunction = CAMediaTimingFunction(name: .easeOut)

        let opacityAnim = CABasicAnimation(keyPath: "opacity")
        opacityAnim.fromValue = 1.0
        opacityAnim.toValue = 0.0
        opacityAnim.duration = 0.6
        opacityAnim.timingFunction = CAMediaTimingFunction(name: .easeOut)

        let lineAnim = CABasicAnimation(keyPath: "lineWidth")
        lineAnim.fromValue = 3.0
        lineAnim.toValue = 0.5
        lineAnim.duration = 0.6

        let group = CAAnimationGroup()
        group.animations = [pathAnim, opacityAnim, lineAnim]
        group.duration = 0.6
        group.fillMode = .forwards
        group.isRemovedOnCompletion = false

        ring.add(group, forKey: "shockwave")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            ring.removeFromSuperlayer()
        }
    }

    /// Returns the layer for the active (main) screen, or the first available.
    private func activeLayer() -> CALayer? {
        guard !layers.isEmpty else { return nil }
        if layers.count == 1 { return layers[0] }

        if let mainScreen = NSScreen.main,
           let idx = NSScreen.screens.firstIndex(of: mainScreen),
           idx < layers.count {
            return layers[idx]
        }
        return layers[0]
    }

    private func createEmitterCell(for preset: ParticlePreset, intensity: Double) -> CAEmitterCell {
        let cell = CAEmitterCell()

        let particleCount = config.particles.count
        let speed = config.particles.speed
        let lifetime = config.particles.lifetime

        cell.birthRate = Float(Double.random(in: Double(particleCount[0])...Double(particleCount[1])) * intensity) * 10
        cell.lifetime = Float(Double.random(in: lifetime[0]...lifetime[1]))
        cell.lifetimeRange = Float(lifetime[1] - lifetime[0]) * 0.3
        cell.velocity = CGFloat(Double.random(in: speed[0]...speed[1]))
        cell.velocityRange = CGFloat(speed[1] - speed[0]) * 0.5
        cell.yAcceleration = CGFloat(config.particles.gravity)
        cell.alphaSpeed = -0.8
        cell.scaleSpeed = -0.15

        switch preset {
        case .rightburst:
            cell.emissionLongitude = 0 // Right
            cell.emissionRange = CGFloat(config.particles.spread)
            cell.color = NSColor(red: 0, green: 1, blue: 1, alpha: 1).cgColor
            cell.redRange = 1.0
            cell.greenRange = 0.2
            cell.blueRange = 0.4
            cell.scale = 0.5

        case .stars:
            cell.emissionLongitude = .pi / 2 // Up
            cell.emissionRange = .pi * 2
            cell.velocity = CGFloat(speed[0]) * 0.5
            cell.color = NSColor(red: 1, green: 1, blue: 0.8, alpha: 1).cgColor
            cell.redRange = 0.2
            cell.greenRange = 0.1
            cell.blueRange = 0.2
            cell.scale = 0.4
            cell.scaleRange = 0.2
            cell.scaleSpeed = 0.05
            cell.yAcceleration = 20

        case .explosion:
            cell.emissionLongitude = 0
            cell.emissionRange = .pi * 2
            cell.color = NSColor(red: 1, green: 0.5, blue: 0, alpha: 1).cgColor
            cell.redRange = 0.0
            cell.greenRange = 0.5
            cell.blueRange = 0.0
            cell.scale = 0.6
            cell.velocityRange = CGFloat(speed[1]) * 0.8

        case .fountain:
            cell.emissionLongitude = .pi / 2 // Up
            cell.emissionRange = 0.4
            cell.yAcceleration = -400
            cell.color = NSColor(red: 0.3, green: 0.8, blue: 1, alpha: 1).cgColor
            cell.redRange = 0.2
            cell.greenRange = 0.3
            cell.blueRange = 0.0
            cell.scale = 0.4

        case .shockwave:
            cell.birthRate = Float(particleCount[0]) * 5
            cell.emissionLongitude = 0
            cell.emissionRange = .pi * 2
            cell.velocity = CGFloat(speed[1]) * 1.5
            cell.yAcceleration = 0
            cell.color = NSColor(red: 0, green: 1, blue: 1, alpha: 1).cgColor
            cell.scale = 0.3
            cell.lifetime = 0.5
            cell.alphaSpeed = -2.0

        case .emoji:
            cell.emissionLongitude = .pi / 2
            cell.emissionRange = .pi
            cell.velocity = CGFloat(speed[0])
            cell.yAcceleration = 30
            cell.spin = 0
            cell.spinRange = .pi
            cell.scale = 0.6
            cell.scaleSpeed = -0.1
            cell.color = NSColor.white.cgColor

        case .disintegrate:
            cell.emissionRange = .pi * 2
            cell.velocity = CGFloat(speed[0]) * 0.3
            cell.velocityRange = CGFloat(speed[1]) * 0.5
            cell.yAcceleration = -50
            cell.color = NSColor(red: 0.6, green: 0.2, blue: 1, alpha: 1).cgColor
            cell.redRange = 0.2
            cell.greenRange = 0.1
            cell.blueRange = 0.0
            cell.scale = 0.4

        case .fire:
            cell.emissionLongitude = -.pi / 2 // Down
            cell.emissionRange = 0.8
            cell.velocity = CGFloat(speed[0]) * 0.6
            cell.yAcceleration = -100
            cell.color = NSColor(red: 1, green: 0.4, blue: 0, alpha: 1).cgColor
            cell.redRange = 0.0
            cell.greenRange = 0.4
            cell.blueRange = 0.0
            cell.scale = 0.5
        }

        // Create a small circle image for the particle content
        cell.contents = ParticleEngine.circleImage

        return cell
    }

    /// Shared circle image for particle content.
    static let circleImage: CGImage = {
        let size = 64
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let context = CGContext(
            data: nil, width: size, height: size, bitsPerComponent: 8,
            bytesPerRow: size * 4, space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        // Radial gradient for soft glow
        let colors = [CGColor.white, CGColor(gray: 1, alpha: 0)] as CFArray
        let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0, 1])!
        let center = CGPoint(x: size / 2, y: size / 2)
        context.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: CGFloat(size / 2), options: [])
        return context.makeImage()!
    }()
}

enum ParticlePreset: String, CaseIterable {
    case rightburst, stars, explosion, fountain
    case shockwave, emoji, disintegrate, fire
}
