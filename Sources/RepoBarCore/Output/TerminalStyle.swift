import Foundation
#if os(Windows)
import WinSDK
import ucrt
#endif

/// ANSI escape codes for terminal styling.
/// Works on modern Windows 10+ terminals and all Unix terminals.
public enum TerminalStyle: Sendable {
    // MARK: - Colors (Foreground)
    case black, red, green, yellow, blue, magenta, cyan, white
    case brightBlack, brightRed, brightGreen, brightYellow
    case brightBlue, brightMagenta, brightCyan, brightWhite

    // MARK: - Styles
    case bold, dim, italic, underline, blink, inverse, hidden, strikethrough

    // MARK: - Reset
    case reset

    /// ANSI escape code for this style.
    public var code: String {
        switch self {
        // Standard colors
        case .black: return "\u{001B}[30m"
        case .red: return "\u{001B}[31m"
        case .green: return "\u{001B}[32m"
        case .yellow: return "\u{001B}[33m"
        case .blue: return "\u{001B}[34m"
        case .magenta: return "\u{001B}[35m"
        case .cyan: return "\u{001B}[36m"
        case .white: return "\u{001B}[37m"

        // Bright colors
        case .brightBlack: return "\u{001B}[90m"
        case .brightRed: return "\u{001B}[91m"
        case .brightGreen: return "\u{001B}[92m"
        case .brightYellow: return "\u{001B}[93m"
        case .brightBlue: return "\u{001B}[94m"
        case .brightMagenta: return "\u{001B}[95m"
        case .brightCyan: return "\u{001B}[96m"
        case .brightWhite: return "\u{001B}[97m"

        // Text styles
        case .bold: return "\u{001B}[1m"
        case .dim: return "\u{001B}[2m"
        case .italic: return "\u{001B}[3m"
        case .underline: return "\u{001B}[4m"
        case .blink: return "\u{001B}[5m"
        case .inverse: return "\u{001B}[7m"
        case .hidden: return "\u{001B}[8m"
        case .strikethrough: return "\u{001B}[9m"

        // Reset
        case .reset: return "\u{001B}[0m"
        }
    }
}

/// Terminal output helper with color support detection.
public struct Terminal: Sendable {
    /// Lock for thread-safe access to colorEnabled.
    private static let colorEnabledLock = NSLock()

    /// Internal storage for colorEnabled state.
    nonisolated(unsafe) private static var _colorEnabled: Bool = {
        // Check NO_COLOR environment variable (https://no-color.org/)
        if ProcessInfo.processInfo.environment["NO_COLOR"] != nil {
            return false
        }

        // Check TERM environment variable
        if let term = ProcessInfo.processInfo.environment["TERM"] {
            if term == "dumb" {
                return false
            }
        }

        // On Windows, try to enable virtual terminal processing
        #if os(Windows)
        enableWindowsVirtualTerminal()
        // Check if stdout is a TTY using Windows API
        let handle = GetStdHandle(STD_OUTPUT_HANDLE)
        if handle == INVALID_HANDLE_VALUE {
            return false
        }
        var mode: DWORD = 0
        return GetConsoleMode(handle, &mode)
        #else
        // Check if stdout is a TTY on Unix
        return isatty(FileHandle.standardOutput.fileDescriptor) != 0
        #endif
    }()

    /// Whether color output is enabled (thread-safe).
    public static var colorEnabled: Bool {
        colorEnabledLock.lock()
        defer { colorEnabledLock.unlock() }
        return _colorEnabled
    }

    /// Force color output on or off (thread-safe).
    public static func setColorEnabled(_ enabled: Bool) {
        colorEnabledLock.lock()
        defer { colorEnabledLock.unlock() }
        _colorEnabled = enabled
    }

    #if os(Windows)
    /// Enable ANSI escape sequence processing on Windows console.
    private static func enableWindowsVirtualTerminal() {
        let handle = GetStdHandle(STD_OUTPUT_HANDLE)
        guard handle != INVALID_HANDLE_VALUE else { return }
        var mode: DWORD = 0
        guard GetConsoleMode(handle, &mode) else { return }
        mode |= DWORD(ENABLE_VIRTUAL_TERMINAL_PROCESSING)
        _ = SetConsoleMode(handle, mode)
    }
    #endif

    /// Apply styles to a string.
    public static func styled(_ text: String, _ styles: TerminalStyle...) -> String {
        guard colorEnabled else { return text }
        let prefix = styles.map(\.code).joined()
        return "\(prefix)\(text)\(TerminalStyle.reset.code)"
    }

    /// Convenience methods for common colors.
    public static func red(_ text: String) -> String { styled(text, .red) }
    public static func green(_ text: String) -> String { styled(text, .green) }
    public static func yellow(_ text: String) -> String { styled(text, .yellow) }
    public static func blue(_ text: String) -> String { styled(text, .blue) }
    public static func cyan(_ text: String) -> String { styled(text, .cyan) }
    public static func magenta(_ text: String) -> String { styled(text, .magenta) }
    public static func white(_ text: String) -> String { styled(text, .white) }
    public static func dim(_ text: String) -> String { styled(text, .dim) }
    public static func bold(_ text: String) -> String { styled(text, .bold) }

    /// Status indicators with colors.
    public static func success(_ text: String) -> String { styled(text, .green) }
    public static func warning(_ text: String) -> String { styled(text, .yellow) }
    public static func error(_ text: String) -> String { styled(text, .red) }
    public static func info(_ text: String) -> String { styled(text, .cyan) }
}

// MARK: - String Extension

extension String {
    /// Apply terminal styles to this string.
    public func styled(_ styles: TerminalStyle...) -> String {
        guard Terminal.colorEnabled else { return self }
        let prefix = styles.map(\.code).joined()
        return "\(prefix)\(self)\(TerminalStyle.reset.code)"
    }
}
