import AppKit
import QuartzCore

/// GPU-rendered fire wall that rises from the bottom of the screen using CAEmitterLayer.
class FireWallRenderer {
    private var layers: [CALayer]
    private var sceneSize: CGSize
    private var config: PowerModeConfig.FireWallConfig

    private var fireContainers: [CALayer] = []
    private var emberEmitters: [CAEmitterLayer] = []
    private var flameEmitters: [CAEmitterLayer] = []
    private var smokeEmitters: [CAEmitterLayer] = []

    private var currentComboLevel: Int = 0
    private var targetHeight: CGFloat = 0
    private var currentHeight: CGFloat = 0
    private var isActive = false
    private var coolDownTimer: DispatchWorkItem?

    init(layers: [CALayer], sceneSize: CGSize, config: PowerModeConfig.FireWallConfig) {
        self.layers = layers
        self.sceneSize = sceneSize
        self.config = config
        setupFire()
    }

    func updateLayers(_ newLayers: [CALayer], sceneSize: CGSize) {
        // Remove old fire layers
        for container in fireContainers {
            container.removeFromSuperlayer()
        }
        fireContainers.removeAll()
        emberEmitters.removeAll()
        flameEmitters.removeAll()
        smokeEmitters.removeAll()

        self.layers = newLayers
        self.sceneSize = sceneSize
        setupFire()
    }

    func updateConfig(_ config: PowerModeConfig.FireWallConfig) {
        self.config = config
    }

    private func setupFire() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        for parentLayer in layers {
            let fireContainer = CALayer()
            fireContainer.frame = CGRect(x: 0, y: 0, width: sceneSize.width, height: sceneSize.height)
            fireContainer.zPosition = -10

            // Ember layer (core heat)
            let ember = createFireEmitter(
                color: NSColor(red: 1, green: 0.8, blue: 0, alpha: 1),
                colorEnd: NSColor(red: 1, green: 0.2, blue: 0, alpha: 0),
                speed: 40, lifetime: 1.5, scale: 0.1, birthRate: 0
            )
            fireContainer.addSublayer(ember)
            emberEmitters.append(ember)

            // Flame layer (visible fire)
            let flame = createFireEmitter(
                color: NSColor(red: 1, green: 0.4, blue: 0, alpha: 0.8),
                colorEnd: NSColor(red: 1, green: 0.1, blue: 0, alpha: 0),
                speed: 60, lifetime: 1.2, scale: 0.2, birthRate: 0
            )
            fireContainer.addSublayer(flame)
            flameEmitters.append(flame)

            // Smoke layer (top wisps)
            let smoke = createFireEmitter(
                color: NSColor(red: 0.3, green: 0.1, blue: 0, alpha: 0.3),
                colorEnd: NSColor(red: 0.1, green: 0.05, blue: 0, alpha: 0),
                speed: 30, lifetime: 2.0, scale: 0.4, birthRate: 0
            )
            fireContainer.addSublayer(smoke)
            smokeEmitters.append(smoke)

            parentLayer.addSublayer(fireContainer)
            fireContainers.append(fireContainer)
        }

        CATransaction.commit()
    }

    private func createFireEmitter(
        color: NSColor, colorEnd: NSColor,
        speed: CGFloat, lifetime: CGFloat, scale: CGFloat, birthRate: CGFloat
    ) -> CAEmitterLayer {
        let emitter = CAEmitterLayer()

        // Position along the bottom of the screen
        emitter.emitterPosition = CGPoint(x: sceneSize.width / 2, y: 0)
        emitter.emitterSize = CGSize(width: sceneSize.width, height: 10)
        emitter.emitterShape = .line
        emitter.renderMode = .additive

        let cell = CAEmitterCell()
        cell.birthRate = Float(birthRate)
        cell.lifetime = Float(lifetime)
        cell.lifetimeRange = Float(lifetime) * 0.3
        cell.velocity = speed
        cell.velocityRange = speed * 0.4
        cell.emissionLongitude = .pi / 2 // Up
        cell.emissionRange = 0.6
        cell.yAcceleration = 10
        cell.scale = scale
        cell.scaleRange = scale * 0.5
        cell.scaleSpeed = -scale * 0.3
        cell.alphaSpeed = -0.5
        cell.color = color.cgColor
        cell.redRange = 0.1
        cell.greenRange = 0.2
        cell.contents = ParticleEngine.circleImage

        emitter.emitterCells = [cell]
        return emitter
    }

    func setComboLevel(_ level: Int) {
        currentComboLevel = level
        if level >= config.minComboLevel {
            isActive = true
            let fraction = min(1.0, Double(level - config.minComboLevel + 1) / 3.0)
            targetHeight = sceneSize.height * CGFloat(config.maxHeightFraction) * CGFloat(fraction)

            let baseBirthRate: Float = 30 * Float(fraction)
            for ember in emberEmitters {
                ember.emitterCells?.first?.birthRate = baseBirthRate * 2
            }
            for flame in flameEmitters {
                flame.emitterCells?.first?.birthRate = baseBirthRate * 1.5
            }
            for smoke in smokeEmitters {
                smoke.emitterCells?.first?.birthRate = baseBirthRate * 0.5
            }
        }
    }

    func coolDown() {
        isActive = false
        targetHeight = 0

        coolDownTimer?.cancel()

        // Gradually reduce birth rates over 2 seconds
        let steps = 20
        let stepInterval = 2.0 / Double(steps)

        for step in 0...steps {
            let fraction = Float(1.0 - Double(step) / Double(steps))
            let item = DispatchWorkItem { [weak self] in
                guard let self = self else { return }
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                for ember in self.emberEmitters {
                    if let cell = ember.emitterCells?.first {
                        cell.birthRate = cell.birthRate * max(0, fraction)
                    }
                }
                for flame in self.flameEmitters {
                    if let cell = flame.emitterCells?.first {
                        cell.birthRate = cell.birthRate * max(0, fraction)
                    }
                }
                for smoke in self.smokeEmitters {
                    if let cell = smoke.emitterCells?.first {
                        cell.birthRate = cell.birthRate * max(0, fraction)
                    }
                }
                CATransaction.commit()
            }

            if step == steps {
                coolDownTimer = item
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + stepInterval * Double(step), execute: item)
        }
    }

    func update(_ currentTime: TimeInterval) {
        // Smooth height interpolation
        let lerpSpeed: CGFloat = 0.05
        currentHeight += (targetHeight - currentHeight) * lerpSpeed
    }

    func setIntensity(_ intensity: Double) {
        let baseBirthRate: Float = 30 * Float(intensity)
        for ember in emberEmitters {
            ember.emitterCells?.first?.birthRate = baseBirthRate * 2
        }
        for flame in flameEmitters {
            flame.emitterCells?.first?.birthRate = baseBirthRate * 1.5
        }
        for smoke in smokeEmitters {
            smoke.emitterCells?.first?.birthRate = baseBirthRate * 0.5
        }
        isActive = intensity > 0
        targetHeight = sceneSize.height * CGFloat(config.maxHeightFraction) * CGFloat(intensity)
    }
}
