import Foundation

/// Tracks combo streaks, levels, and timeouts.
class ComboTracker {
    private(set) var streak: Int = 0
    private(set) var level: Int = 0
    private(set) var maxStreak: Int = 0
    private var lastEventTime: TimeInterval = 0
    private var comboConfig: PowerModeConfig.ComboConfig

    var onLevelChange: ((Int) -> Void)?
    var onStreakChange: ((Int) -> Void)?
    var onReset: (() -> Void)?

    init(config: PowerModeConfig.ComboConfig = .defaults) {
        self.comboConfig = config
    }

    convenience init(timeout: TimeInterval) {
        var config = PowerModeConfig.ComboConfig.defaults
        config.timeout = timeout
        self.init(config: config)
    }

    func updateConfig(_ config: PowerModeConfig.ComboConfig) {
        self.comboConfig = config
    }

    func increment() {
        streak += 1
        maxStreak = max(maxStreak, streak)
        lastEventTime = ProcessInfo.processInfo.systemUptime
        onStreakChange?(streak)

        let newLevel = computeLevel()
        if newLevel != level {
            level = newLevel
            onLevelChange?(level)
        }
    }

    func reset() {
        streak = 0
        level = 0
        lastEventTime = 0
        onReset?()
    }

    func update(_ currentTime: TimeInterval) {
        guard streak > 0 else { return }

        let elapsed = ProcessInfo.processInfo.systemUptime - lastEventTime
        if elapsed > comboConfig.timeout {
            reset()
        }
    }

    /// Fraction of timeout remaining (1.0 = full, 0.0 = expired).
    var timeoutFraction: Double {
        guard streak > 0, lastEventTime > 0 else { return 0 }
        let elapsed = ProcessInfo.processInfo.systemUptime - lastEventTime
        return max(0, 1.0 - elapsed / comboConfig.timeout)
    }

    /// The exclamation to show (if at an exclamation interval).
    var exclamation: String? {
        guard streak > 0,
              streak % comboConfig.exclamationInterval == 0,
              !comboConfig.exclamations.isEmpty else { return nil }
        let idx = min(
            (streak / comboConfig.exclamationInterval) - 1,
            comboConfig.exclamations.count - 1
        )
        return comboConfig.exclamations[max(0, idx)]
    }

    private func computeLevel() -> Int {
        for (i, threshold) in comboConfig.thresholds.enumerated().reversed() {
            if streak >= threshold {
                return i + 1
            }
        }
        return 0
    }

    func simulateCombo(count: Int) {
        for _ in 0..<count {
            increment()
        }
    }
}
