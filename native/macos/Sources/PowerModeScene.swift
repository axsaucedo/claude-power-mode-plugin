import AppKit
import QuartzCore

/// Main effects controller that orchestrates all power mode effects using Core Animation.
class PowerModeScene {
    private var particleEngine: ParticleEngine!
    private var comboTracker: ComboTracker!
    private var comboHUD: ComboHUD!
    private var screenShake: ScreenShake!
    private var fireWall: FireWallRenderer!
    private var config: PowerModeConfig = .defaults

    private var effectsLayers: [CALayer] = []
    private var hudLayers: [CALayer] = []
    private var fireLayers: [CALayer] = []
    private var rootLayers: [CALayer] = []
    private var windows: [OverlayWindow] = []

    private var sceneSize: CGSize
    private var isPaused = false
    private var displayLink: CVDisplayLink?
    private var lastUpdateTime: TimeInterval = 0

    var activeParticleCount: Int {
        particleEngine?.activeCount ?? 0
    }

    init(size: CGSize, layers: [CALayer], windows: [OverlayWindow]) {
        self.sceneSize = size
        self.rootLayers = layers
        self.windows = windows
        setupLayers()
        setupSubsystems()
        startDisplayLink()
    }

    func updateScreens(size: CGSize, layers: [CALayer], windows: [OverlayWindow]) {
        stopDisplayLink()

        self.sceneSize = size
        self.rootLayers = layers
        self.windows = windows

        effectsLayers.removeAll()
        hudLayers.removeAll()
        fireLayers.removeAll()

        setupLayers()

        // Re-attach subsystems to new layers
        particleEngine.updateLayers(effectsLayers)
        comboHUD.updateLayers(hudLayers, sceneSize: size)
        fireWall.updateLayers(fireLayers, sceneSize: size)
        screenShake.updateWindows(windows)

        startDisplayLink()
    }

    private func setupLayers() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        for rootLayer in rootLayers {
            let fireLayer = CALayer()
            fireLayer.frame = rootLayer.bounds
            fireLayer.zPosition = -10
            rootLayer.addSublayer(fireLayer)
            fireLayers.append(fireLayer)

            let effectsLayer = CALayer()
            effectsLayer.frame = rootLayer.bounds
            effectsLayer.zPosition = 0
            rootLayer.addSublayer(effectsLayer)
            effectsLayers.append(effectsLayer)

            let hudLayer = CALayer()
            hudLayer.frame = rootLayer.bounds
            hudLayer.zPosition = 100
            rootLayer.addSublayer(hudLayer)
            hudLayers.append(hudLayer)
        }

        CATransaction.commit()
    }

    private func setupSubsystems() {
        particleEngine = ParticleEngine(layers: effectsLayers, config: config)
        comboTracker = ComboTracker(config: config.combo)
        comboHUD = ComboHUD(layers: hudLayers, sceneSize: sceneSize, config: config.combo)
        screenShake = ScreenShake(windows: windows, config: config.shake)
        fireWall = FireWallRenderer(layers: fireLayers, sceneSize: sceneSize, config: config.fireWall)

        comboTracker.onLevelChange = { [weak self] level in
            self?.comboHUD.updateLevel(level)
            self?.fireWall.setComboLevel(level)
        }
        comboTracker.onStreakChange = { [weak self] streak in
            self?.comboHUD.updateStreak(streak)
        }
        comboTracker.onReset = { [weak self] in
            self?.comboHUD.reset()
            self?.fireWall.coolDown()
        }
    }

    func configure(with config: PowerModeConfig) {
        self.config = config
        particleEngine?.updateConfig(config)
        comboTracker?.updateConfig(config.combo)
        comboHUD?.updateConfig(config.combo)
        screenShake?.updateConfig(config.shake)
        fireWall?.updateConfig(config.fireWall)
    }

    func handleEvent(_ event: IPCEvent) {
        guard !isPaused else { return }

        switch event.type {
        case .edit, .write:
            triggerEditEffect()
        case .bash:
            triggerBashEffect()
        case .prompt:
            triggerPromptEffect()
        case .stop:
            triggerStopEffect()
        case .toggle:
            toggleEffects()
        case .preset:
            if let preset = event.preset {
                particleEngine.setPreset(preset)
            }
        case .unknown:
            break
        }
    }

    private func triggerEditEffect() {
        comboTracker.increment()
        let level = comboTracker.level

        // Particles at random position in center region
        let x = CGFloat.random(in: sceneSize.width * 0.2...sceneSize.width * 0.8)
        let y = CGFloat.random(in: sceneSize.height * 0.3...sceneSize.height * 0.7)
        particleEngine.burst(at: CGPoint(x: x, y: y), intensity: 1.0 + Double(level) * 0.3)

        // Screen shake at higher combo levels
        if config.shake.enabled && level >= config.shake.minComboLevel {
            let magnitude = config.shake.baseMagnitude + config.shake.magnitudePerLevel * Double(level)
            screenShake.trigger(magnitude: magnitude)
        }

        // Fire wall at highest combo levels
        if config.fireWall.enabled && level >= config.fireWall.minComboLevel {
            fireWall.setComboLevel(level)
        }
    }

    private func triggerBashEffect() {
        comboTracker.increment()
        let x = sceneSize.width / 2
        let y = sceneSize.height / 2
        particleEngine.shockwave(at: CGPoint(x: x, y: y))
    }

    private func triggerPromptEffect() {
        comboTracker.increment()
        let x = CGFloat.random(in: sceneSize.width * 0.3...sceneSize.width * 0.7)
        let y = CGFloat.random(in: sceneSize.height * 0.4...sceneSize.height * 0.6)
        particleEngine.burst(at: CGPoint(x: x, y: y), intensity: 0.5)
    }

    private func triggerStopEffect() {
        comboTracker.reset()
    }

    private func toggleEffects() {
        isPaused = !isPaused
    }

    // MARK: - Display Link

    private func startDisplayLink() {
        var link: CVDisplayLink?
        CVDisplayLinkCreateWithActiveCGDisplays(&link)
        guard let link = link else { return }
        displayLink = link

        CVDisplayLinkSetOutputHandler(link) { [weak self] _, inNow, _, _, _ in
            let now = Double(inNow.pointee.videoTime) / Double(inNow.pointee.videoTimeScale)
            DispatchQueue.main.async {
                self?.update(now)
            }
            return kCVReturnSuccess
        }
        CVDisplayLinkStart(link)
    }

    private func stopDisplayLink() {
        if let link = displayLink {
            CVDisplayLinkStop(link)
        }
        displayLink = nil
    }

    private func update(_ currentTime: TimeInterval) {
        guard !isPaused else { return }
        comboTracker?.update(currentTime)
        fireWall?.update(currentTime)
    }

    deinit {
        stopDisplayLink()
    }
}
