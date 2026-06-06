import Foundation
import IOKit.pwr_mgt

enum PowerFeature: String, CaseIterable, Identifiable {
    case displayAwake
    case idleSystemAwake
    case enhancedAwake

    var id: String { rawValue }

    var title: String {
        switch self {
        case .displayAwake:
            "保持屏幕亮"
        case .idleSystemAwake:
            "阻止系统睡眠"
        case .enhancedAwake:
            "增强保持唤醒"
        }
    }

    var subtitle: String {
        switch self {
        case .displayAwake:
            "阻止显示器因空闲自动关闭"
        case .idleSystemAwake:
            "阻止 Mac 因空闲进入睡眠"
        case .enhancedAwake:
            "减少系统电源管理触发休眠"
        }
    }

    var assertionType: CFString {
        switch self {
        case .displayAwake:
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString
        case .idleSystemAwake:
            kIOPMAssertionTypePreventUserIdleSystemSleep as CFString
        case .enhancedAwake:
            kIOPMAssertionTypePreventSystemSleep as CFString
        }
    }

    var reason: String {
        "NoSleep - \(title)"
    }
}
