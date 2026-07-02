import Combine
import Foundation

struct FeatureState: Equatable {
    var isEnabled = false
    var expiresAt: Date?
    var lastError: String?
}

@MainActor
final class NoSleepStore: ObservableObject {
    @Published private(set) var states: [PowerFeature: FeatureState]
    @Published var selectedDurations: [PowerFeature: TimeInterval]
    @Published var unifiedDuration: TimeInterval = DurationOption.oneHour.seconds

    @Published private(set) var lidSleepDisabled = false
    @Published private(set) var lidSleepBusy = false
    @Published var lidSleepError: String?

    private let assertions = PowerAssertionManager()
    private let lidSleepController = LidSleepController()
    private var timer: Timer?

    init() {
        states = Dictionary(uniqueKeysWithValues: PowerFeature.allCases.map { ($0, FeatureState()) })
        selectedDurations = Dictionary(uniqueKeysWithValues: PowerFeature.allCases.map { ($0, DurationOption.oneHour.seconds) })
        lidSleepDisabled = lidSleepController.currentDisableSleepValue() ?? false

        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
    }

    var hasActiveFeature: Bool {
        states.values.contains { $0.isEnabled } || lidSleepDisabled
    }

    var activeFeatureCount: Int {
        states.values.filter { $0.isEnabled }.count + (lidSleepDisabled ? 1 : 0)
    }

    var nearestRemainingText: String? {
        let remaining = PowerFeature.allCases
            .compactMap { remainingSeconds(for: $0) }
            .filter { $0 > 0 }
            .min()

        guard let remaining else {
            return nil
        }

        return formatRemaining(remaining)
    }

    func state(for feature: PowerFeature) -> FeatureState {
        states[feature] ?? FeatureState()
    }

    func isEnabled(_ feature: PowerFeature) -> Bool {
        state(for: feature).isEnabled
    }

    func toggle(_ feature: PowerFeature, enabled: Bool) {
        if enabled {
            enable(feature, duration: selectedDurations[feature] ?? DurationOption.oneHour.seconds)
        } else {
            disable(feature)
        }
    }

    func enable(_ feature: PowerFeature, duration: TimeInterval) {
        do {
            try assertions.enable(feature)
            selectedDurations[feature] = duration
            states[feature] = FeatureState(
                isEnabled: true,
                expiresAt: Date().addingTimeInterval(duration),
                lastError: nil
            )
        } catch {
            states[feature] = FeatureState(
                isEnabled: false,
                expiresAt: nil,
                lastError: error.localizedDescription
            )
        }
    }

    func disable(_ feature: PowerFeature) {
        assertions.disable(feature)
        states[feature] = FeatureState(isEnabled: false, expiresAt: nil, lastError: nil)
    }

    func disableAll() {
        assertions.disableAll()
        for feature in PowerFeature.allCases {
            states[feature] = FeatureState(isEnabled: false, expiresAt: nil, lastError: nil)
        }

        if lidSleepDisabled {
            toggleLidSleepDisabled(false)
        }
    }

    func toggleLidSleepDisabled(_ enabled: Bool) {
        guard !lidSleepBusy else {
            return
        }

        lidSleepBusy = true
        lidSleepError = nil

        // pmset requires administrator privileges, which surfaces a blocking
        // system authorization dialog. Running this synchronously mirrors how
        // other privileged-command apps behave while that modal is on screen.
        do {
            try lidSleepController.setDisableSleep(enabled)
            lidSleepDisabled = enabled
        } catch {
            lidSleepError = error.localizedDescription
        }

        lidSleepBusy = false
    }

    func applyUnifiedDuration() {
        for feature in PowerFeature.allCases where isEnabled(feature) {
            enable(feature, duration: unifiedDuration)
        }
    }

    func remainingSeconds(for feature: PowerFeature) -> Int? {
        guard let expiresAt = states[feature]?.expiresAt else {
            return nil
        }

        return max(0, Int(ceil(expiresAt.timeIntervalSinceNow)))
    }

    func remainingText(for feature: PowerFeature) -> String {
        guard isEnabled(feature), let remaining = remainingSeconds(for: feature) else {
            return "未启用"
        }

        return formatRemaining(remaining)
    }

    func formatRemaining(_ seconds: Int) -> String {
        if seconds < 60 {
            return "\(seconds) 秒"
        }

        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60

        if hours > 0 {
            return minutes > 0 ? "\(hours) 小时 \(minutes) 分钟" : "\(hours) 小时"
        }

        return "\(minutes) 分钟"
    }

    private func tick() {
        let now = Date()
        var shouldRefresh = false

        for feature in PowerFeature.allCases {
            guard let state = states[feature],
                  state.isEnabled,
                  let expiresAt = state.expiresAt,
                  expiresAt <= now else {
                continue
            }

            assertions.disable(feature)
            states[feature] = FeatureState(isEnabled: false, expiresAt: nil, lastError: nil)
            shouldRefresh = true
        }

        if hasActiveFeature || shouldRefresh {
            objectWillChange.send()
        }
    }
}

enum DurationOption: String, CaseIterable, Identifiable {
    case fifteenMinutes
    case thirtyMinutes
    case oneHour
    case twoHours
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fifteenMinutes:
            "15 分钟"
        case .thirtyMinutes:
            "30 分钟"
        case .oneHour:
            "1 小时"
        case .twoHours:
            "2 小时"
        case .custom:
            "自定义"
        }
    }

    var seconds: TimeInterval {
        switch self {
        case .fifteenMinutes:
            15 * 60
        case .thirtyMinutes:
            30 * 60
        case .oneHour:
            60 * 60
        case .twoHours:
            2 * 60 * 60
        case .custom:
            60 * 60
        }
    }

    static func option(for seconds: TimeInterval) -> DurationOption {
        firstPreset(matching: seconds) ?? .custom
    }

    static func firstPreset(matching seconds: TimeInterval) -> DurationOption? {
        allCases.first { $0 != .custom && abs($0.seconds - seconds) < 0.5 }
    }
}
