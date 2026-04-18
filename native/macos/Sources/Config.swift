import Foundation

/// Configuration for Power Mode, loaded from JSON.
struct PowerModeConfig: Codable {
    var engine: EngineConfig
    var particles: ParticleConfig
    var combo: ComboConfig
    var shake: ShakeConfig
    var fireWall: FireWallConfig

    enum CodingKeys: String, CodingKey {
        case engine, particles, combo, shake
        case fireWall = "fire_wall"
    }

    struct EngineConfig: Codable {
        var fps: Int

        static let defaults = EngineConfig(fps: 60)
    }

    struct ParticleConfig: Codable {
        var preset: String
        var count: [Int]
        var lifetime: [Double]
        var speed: [Double]
        var gravity: Double
        var drag: Double
        var spread: Double
        var glowEnabled: Bool
        var bloomRadius: Double
        var bloomIntensity: Double
        var additiveBlend: Bool

        static let defaults = ParticleConfig(
            preset: "rightburst",
            count: [8, 15],
            lifetime: [0.3, 0.8],
            speed: [100, 300],
            gravity: -200,
            drag: 0.95,
            spread: 1.2,
            glowEnabled: true,
            bloomRadius: 8.0,
            bloomIntensity: 0.6,
            additiveBlend: true
        )

        enum CodingKeys: String, CodingKey {
            case preset, count, lifetime, speed, gravity, drag, spread
            case glowEnabled = "glow"
            case bloomRadius = "bloom_radius"
            case bloomIntensity = "bloom_intensity"
            case additiveBlend = "additive_blend"
        }
    }

    struct ComboConfig: Codable {
        var enabled: Bool
        var position: String
        var timeout: Double
        var comboBoxDisappearSeconds: Double
        var thresholds: [Int]
        var levelColors: [[Double]]
        var exclamations: [String]
        var exclamationInterval: Int
        var glowEnabled: Bool
        var scalePop: Bool

        static let defaults = ComboConfig(
            enabled: true,
            position: "top-right",
            timeout: 3.0,
            comboBoxDisappearSeconds: 2.0,
            thresholds: [10, 25, 50, 100, 200],
            levelColors: [
                [0.0, 1.0, 0.5, 1.0],
                [0.0, 0.9, 1.0, 1.0],
                [1.0, 0.2, 0.6, 1.0],
                [0.6, 0.2, 1.0, 1.0],
                [1.0, 0.1, 0.1, 1.0]
            ],
            exclamations: [
                "NICE!", "GREAT!", "AWESOME!", "INCREDIBLE!",
                "UNSTOPPABLE!", "GODLIKE!", "LEGENDARY!", "BEYOND!"
            ],
            exclamationInterval: 10,
            glowEnabled: true,
            scalePop: true
        )

        enum CodingKeys: String, CodingKey {
            case enabled, position, timeout, thresholds
            case comboBoxDisappearSeconds = "combo_box_disappear_seconds"
            case levelColors = "level_colors"
            case exclamations
            case exclamationInterval = "exclamation_interval"
            case glowEnabled = "glow_enabled"
            case scalePop = "scale_pop"
        }
    }

    struct ShakeConfig: Codable {
        var enabled: Bool
        var minComboLevel: Int
        var baseMagnitude: Double
        var magnitudePerLevel: Double
        var duration: Double
        var damping: Double
        var motionBlur: Bool
        var bloomFlash: Bool

        static let defaults = ShakeConfig(
            enabled: true,
            minComboLevel: 2,
            baseMagnitude: 3.0,
            magnitudePerLevel: 2.0,
            duration: 0.15,
            damping: 0.7,
            motionBlur: true,
            bloomFlash: true
        )

        enum CodingKeys: String, CodingKey {
            case enabled
            case minComboLevel = "min_combo_level"
            case baseMagnitude = "base_magnitude"
            case magnitudePerLevel = "magnitude_per_level"
            case duration, damping
            case motionBlur = "motion_blur"
            case bloomFlash = "bloom_flash"
        }
    }

    struct FireWallConfig: Codable {
        var enabled: Bool
        var minComboLevel: Int
        var maxHeightFraction: Double
        var layers: [String]
        var turbulenceStrength: Double
        var colorGradient: [[Double]]
        var bloomEnabled: Bool

        static let defaults = FireWallConfig(
            enabled: true,
            minComboLevel: 3,
            maxHeightFraction: 0.25,
            layers: ["ember", "flame", "smoke"],
            turbulenceStrength: 50.0,
            colorGradient: [
                [1.0, 0.1, 0.0, 1.0],
                [1.0, 0.4, 0.0, 1.0],
                [1.0, 0.7, 0.0, 1.0],
                [1.0, 0.9, 0.3, 1.0],
                [0.3, 0.1, 0.0, 0.5]
            ],
            bloomEnabled: true
        )

        enum CodingKeys: String, CodingKey {
            case enabled
            case minComboLevel = "min_combo_level"
            case maxHeightFraction = "max_height_fraction"
            case layers
            case turbulenceStrength = "turbulence_strength"
            case colorGradient = "color_gradient"
            case bloomEnabled = "bloom_enabled"
        }
    }

    static let defaults = PowerModeConfig(
        engine: .defaults,
        particles: .defaults,
        combo: .defaults,
        shake: .defaults,
        fireWall: .defaults
    )

    /// Load configuration from the POWER_MODE_CONFIG environment variable path,
    /// falling back to defaults for any missing values.
    static func load() -> PowerModeConfig {
        guard let configPath = ProcessInfo.processInfo.environment["POWER_MODE_CONFIG"],
              let data = FileManager.default.contents(atPath: configPath) else {
            NSLog("No config file found, using defaults")
            return .defaults
        }

        let decoder = JSONDecoder()
        do {
            let config = try decoder.decode(PowerModeConfig.self, from: data)
            NSLog("Config loaded from \(configPath)")
            return config
        } catch {
            NSLog("Failed to parse config: \(error). Using defaults.")
            return .defaults
        }
    }
}
