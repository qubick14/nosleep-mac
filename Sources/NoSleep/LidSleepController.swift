import Foundation

/// Controls macOS's system-wide `pmset disablesleep` setting, which is the
/// only way to prevent sleep when the lid is closed and no external display
/// is attached. This requires administrator privileges for every change.
final class LidSleepController {
    func setDisableSleep(_ disable: Bool) throws {
        let value = disable ? "1" : "0"
        let script = "do shell script \"/usr/bin/pmset disablesleep \(value)\" with administrator privileges"

        guard let appleScript = NSAppleScript(source: script) else {
            throw LidSleepError.scriptCreationFailed
        }

        var errorDict: NSDictionary?
        appleScript.executeAndReturnError(&errorDict)

        if let errorDict {
            let number = errorDict[NSAppleScript.errorNumber] as? Int
            let message = errorDict[NSAppleScript.errorMessage] as? String
            throw LidSleepError.commandFailed(number: number, message: message)
        }
    }

    /// Reads the current `disablesleep` value without requiring privileges.
    func currentDisableSleepValue() -> Bool? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["-g"]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()

        do {
            try process.run()
        } catch {
            return nil
        }

        process.waitUntilExit()

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8) else {
            return nil
        }

        for line in output.split(separator: "\n") where line.contains("disablesleep") {
            return line.split(separator: " ").last == "1"
        }

        return nil
    }
}

enum LidSleepError: LocalizedError {
    case scriptCreationFailed
    case commandFailed(number: Int?, message: String?)

    var errorDescription: String? {
        switch self {
        case .scriptCreationFailed:
            return "无法创建授权脚本。"
        case let .commandFailed(number, message):
            if number == -128 {
                return "已取消管理员授权。"
            }
            return "执行 pmset 失败：\(message ?? "未知错误")"
        }
    }
}
