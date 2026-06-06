import Foundation
import IOKit.pwr_mgt

final class PowerAssertionManager {
    private var assertions: [PowerFeature: IOPMAssertionID] = [:]

    func enable(_ feature: PowerFeature) throws {
        if assertions[feature] != nil {
            return
        }

        var assertionID = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithName(
            feature.assertionType,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            feature.reason as CFString,
            &assertionID
        )

        guard result == kIOReturnSuccess else {
            throw PowerAssertionError.createFailed(feature: feature, code: result)
        }

        assertions[feature] = assertionID
    }

    func disable(_ feature: PowerFeature) {
        guard let assertionID = assertions.removeValue(forKey: feature) else {
            return
        }

        IOPMAssertionRelease(assertionID)
    }

    func disableAll() {
        for feature in Array(assertions.keys) {
            disable(feature)
        }
    }
}

enum PowerAssertionError: LocalizedError {
    case createFailed(feature: PowerFeature, code: IOReturn)

    var errorDescription: String? {
        switch self {
        case let .createFailed(feature, code):
            "\(feature.title) 启用失败，系统返回 \(code)。"
        }
    }
}
