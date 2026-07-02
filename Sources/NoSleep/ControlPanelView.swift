import SwiftUI

struct ControlPanelView: View {
    @ObservedObject var store: NoSleepStore

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            VStack(spacing: 12) {
                ForEach(PowerFeature.allCases) { feature in
                    FeatureControlView(feature: feature, store: store)
                }

                LidSleepControlView(store: store)
            }

            Divider()

            unifiedTimer

            Divider()

            HStack {
                Button("全部恢复") {
                    store.disableAll()
                }
                .keyboardShortcut("r")
                .disabled(!store.hasActiveFeature)

                Spacer()

                Button("退出 NoSleep") {
                    store.disableAll()
                    NSApp.terminate(nil)
                }
                .keyboardShortcut("q")
            }
        }
        .padding(18)
        .frame(width: 390)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Image(systemName: store.hasActiveFeature ? "moon.fill" : "moon")
                    .font(.title2)
                    .foregroundStyle(store.hasActiveFeature ? .blue : .secondary)

                Text("NoSleep")
                    .font(.title2.weight(.semibold))

                Spacer()

                Text(store.hasActiveFeature ? "\(store.activeFeatureCount) 项启用" : "未启用")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(store.hasActiveFeature ? .blue : .secondary)
            }

            Text("控制 Mac 的空闲睡眠和屏幕关闭行为")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var unifiedTimer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("统一倒计时")
                .font(.headline)

            HStack(spacing: 8) {
                DurationPicker(
                    duration: $store.unifiedDuration,
                    menuTitle: "统一时间"
                )

                Button("应用到已启用项") {
                    store.applyUnifiedDuration()
                }
                .disabled(!store.hasActiveFeature)
            }
        }
    }
}

struct FeatureControlView: View {
    let feature: PowerFeature

    @ObservedObject var store: NoSleepStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Toggle(
                    isOn: Binding(
                        get: { store.isEnabled(feature) },
                        set: { store.toggle(feature, enabled: $0) }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(feature.title)
                            .font(.headline)

                        Text(feature.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .toggleStyle(.switch)

                Spacer(minLength: 8)

                Text(store.remainingText(for: feature))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(store.isEnabled(feature) ? .blue : .secondary)
                    .frame(minWidth: 76, alignment: .trailing)
            }

            HStack(spacing: 8) {
                DurationPicker(
                    duration: Binding(
                        get: { store.selectedDurations[feature] ?? DurationOption.oneHour.seconds },
                        set: { duration in
                            store.selectedDurations[feature] = duration
                            if store.isEnabled(feature) {
                                store.enable(feature, duration: duration)
                            }
                        }
                    ),
                    menuTitle: "持续时间"
                )

                if store.isEnabled(feature) {
                    Button("重新计时") {
                        store.enable(feature, duration: store.selectedDurations[feature] ?? DurationOption.oneHour.seconds)
                    }
                }
            }

            if let error = store.state(for: feature).lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .padding(12)
        .background(.quaternary.opacity(0.55), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct LidSleepControlView: View {
    @ObservedObject var store: NoSleepStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Toggle(
                    isOn: Binding(
                        get: { store.lidSleepDisabled },
                        set: { store.toggleLidSleepDisabled($0) }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("合盖不休眠")
                            .font(.headline)

                        Text("彻底禁用系统睡眠，合上屏幕也不会休眠或关机，需要管理员密码")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .toggleStyle(.switch)
                .disabled(store.lidSleepBusy)

                Spacer(minLength: 8)

                if store.lidSleepBusy {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            if store.lidSleepDisabled {
                Text("已彻底禁用系统睡眠，请记得手动关闭，否则合盖后会持续耗电")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }

            if let error = store.lidSleepError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .padding(12)
        .background(.quaternary.opacity(0.55), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct DurationPicker: View {
    @Binding var duration: TimeInterval

    let menuTitle: String

    @State private var customMinutes = 60

    var body: some View {
        HStack(spacing: 8) {
            Picker(menuTitle, selection: selectedOption) {
                ForEach(DurationOption.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 118)

            if DurationOption.option(for: duration) == .custom {
                Stepper(value: customMinutesBinding, in: 1...1440, step: 5) {
                    Text("\(customMinutes) 分钟")
                        .font(.caption.monospacedDigit())
                        .frame(width: 76, alignment: .leading)
                }
            }
        }
        .onAppear {
            customMinutes = max(1, Int(duration / 60))
        }
    }

    private var selectedOption: Binding<DurationOption> {
        Binding(
            get: {
                DurationOption.option(for: duration)
            },
            set: { option in
                if option == .custom {
                    duration = TimeInterval(max(1, customMinutes) * 60)
                } else {
                    duration = option.seconds
                    customMinutes = Int(option.seconds / 60)
                }
            }
        )
    }

    private var customMinutesBinding: Binding<Int> {
        Binding(
            get: {
                customMinutes
            },
            set: { minutes in
                customMinutes = minutes
                duration = TimeInterval(minutes * 60)
            }
        )
    }
}
