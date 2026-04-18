import XCTest
@testable import PowerMode

final class ConfigTests: XCTestCase {
    func testDefaultConfig() {
        let config = PowerModeConfig.defaults
        XCTAssertEqual(config.engine.fps, 60)
        XCTAssertEqual(config.particles.preset, "rightburst")
        XCTAssertTrue(config.combo.enabled)
        XCTAssertTrue(config.shake.enabled)
        XCTAssertTrue(config.fireWall.enabled)
    }

    func testDefaultParticleConfig() {
        let config = PowerModeConfig.ParticleConfig.defaults
        XCTAssertEqual(config.count, [8, 15])
        XCTAssertEqual(config.lifetime, [0.3, 0.8])
        XCTAssertEqual(config.speed, [100, 300])
        XCTAssertEqual(config.gravity, -200)
        XCTAssertEqual(config.drag, 0.95)
        XCTAssertTrue(config.glowEnabled)
    }

    func testDefaultComboConfig() {
        let config = PowerModeConfig.ComboConfig.defaults
        XCTAssertEqual(config.timeout, 3.0)
        XCTAssertEqual(config.comboBoxDisappearSeconds, 2.0)
        XCTAssertEqual(config.thresholds, [10, 25, 50, 100, 200])
        XCTAssertEqual(config.levelColors.count, 5)
        XCTAssertEqual(config.exclamations.count, 8)
        XCTAssertEqual(config.exclamationInterval, 10)
    }

    func testDefaultShakeConfig() {
        let config = PowerModeConfig.ShakeConfig.defaults
        XCTAssertEqual(config.minComboLevel, 2)
        XCTAssertEqual(config.baseMagnitude, 3.0)
        XCTAssertEqual(config.magnitudePerLevel, 2.0)
        XCTAssertEqual(config.duration, 0.15)
        XCTAssertTrue(config.bloomFlash)
    }

    func testDefaultFireWallConfig() {
        let config = PowerModeConfig.FireWallConfig.defaults
        XCTAssertEqual(config.minComboLevel, 3)
        XCTAssertEqual(config.maxHeightFraction, 0.25)
        XCTAssertEqual(config.layers, ["ember", "flame", "smoke"])
        XCTAssertTrue(config.bloomEnabled)
    }

    func testConfigLoadFallsBackToDefaults() {
        // With no POWER_MODE_CONFIG env var, should use defaults
        let config = PowerModeConfig.load()
        XCTAssertEqual(config.engine.fps, 60)
        XCTAssertEqual(config.particles.preset, "rightburst")
    }

    func testParticlePresetEnum() {
        XCTAssertEqual(ParticlePreset.allCases.count, 8)
        XCTAssertNotNil(ParticlePreset(rawValue: "rightburst"))
        XCTAssertNotNil(ParticlePreset(rawValue: "fire"))
        XCTAssertNil(ParticlePreset(rawValue: "nonexistent"))
    }

    func testConfigRoundTripsFromJSON() throws {
        let json = """
        {
            "engine": {"fps": 30},
            "particles": {"preset":"stars","count":[5,10],"lifetime":[0.2,0.5],"speed":[50,150],"gravity":-100,"drag":0.9,"spread":1.0,"glow":true,"bloom_radius":4.0,"bloom_intensity":0.3,"additive_blend":false},
            "combo": {"enabled":false,"position":"top-left","timeout":2.0,"combo_box_disappear_seconds":1.5,"thresholds":[5],"level_colors":[[1,0,0,1]],"exclamations":["WOW!"],"exclamation_interval":5,"glow_enabled":false,"scale_pop":false},
            "shake": {"enabled":false,"min_combo_level":1,"base_magnitude":1.0,"magnitude_per_level":1.0,"duration":0.1,"damping":0.5,"motion_blur":false,"bloom_flash":false},
            "fire_wall": {"enabled":false,"min_combo_level":1,"max_height_fraction":0.1,"layers":["ember"],"turbulence_strength":10.0,"color_gradient":[[1,0,0,1]],"bloom_enabled":false}
        }
        """
        let data = json.data(using: .utf8)!
        let config = try JSONDecoder().decode(PowerModeConfig.self, from: data)
        XCTAssertEqual(config.engine.fps, 30)
        XCTAssertEqual(config.particles.preset, "stars")
        XCTAssertFalse(config.combo.enabled)
        XCTAssertEqual(config.combo.comboBoxDisappearSeconds, 1.5)
        XCTAssertFalse(config.shake.enabled)
        XCTAssertFalse(config.fireWall.enabled)
        XCTAssertEqual(config.fireWall.layers, ["ember"])
    }

    func testComboBoxDisappearSecondsRoundTrip() throws {
        let config = PowerModeConfig.defaults
        let data = try JSONEncoder().encode(config)
        let decoded = try JSONDecoder().decode(PowerModeConfig.self, from: data)
        XCTAssertEqual(decoded.combo.comboBoxDisappearSeconds, 2.0)

        // Modify and re-encode
        var modified = config
        modified.combo.comboBoxDisappearSeconds = 5.0
        let modData = try JSONEncoder().encode(modified)
        let modDecoded = try JSONDecoder().decode(PowerModeConfig.self, from: modData)
        XCTAssertEqual(modDecoded.combo.comboBoxDisappearSeconds, 5.0)
    }
}
