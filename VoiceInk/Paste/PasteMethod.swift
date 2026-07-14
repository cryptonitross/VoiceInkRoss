import Foundation

enum PasteMethod: String, CaseIterable, Identifiable {
    /// Uses regular clipboard paste in local apps and automatically switches
    /// to Unicode keystrokes while TeamViewer is focused.
    case automatic = "automatic"
    case standard = "default"
    case appleScript = "appleScript"
    /// Types the transcript as Unicode keystrokes instead of pasting from the
    /// clipboard. The only method that works inside TeamViewer / RDP / VNC
    /// remote windows, where clipboard sync to the remote host is unreliable.
    case remoteDesktop = "remoteDesktop"

    static let userDefaultsKey = "pasteMethod"
    static let legacyAppleScriptPasteKey = "useAppleScriptPaste"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .automatic:
            return "Automatic (TeamViewer + Local Apps)"
        case .standard:
            return "Default"
        case .appleScript:
            return "AppleScript"
        case .remoteDesktop:
            return "Remote Desktop (TeamViewer / RDP / VNC)"
        }
    }

    /// Resolves the configured preference to the method that should be used
    /// for the app currently receiving the transcription.
    func resolved(for bundleIdentifier: String?) -> PasteMethod {
        guard self == .automatic else { return self }
        guard let bundleIdentifier else { return .standard }

        return bundleIdentifier.lowercased().hasPrefix("com.teamviewer.")
            ? .remoteDesktop
            : .standard
    }

    static func current(in defaults: UserDefaults = .standard) -> PasteMethod {
        if let rawValue = defaults.string(forKey: userDefaultsKey),
           let method = PasteMethod(rawValue: rawValue) {
            return method
        }

        return defaults.bool(forKey: legacyAppleScriptPasteKey) ? .appleScript : .standard
    }

    static func setCurrent(_ method: PasteMethod, in defaults: UserDefaults = .standard) {
        defaults.set(method.rawValue, forKey: userDefaultsKey)
        defaults.set(method == .appleScript, forKey: legacyAppleScriptPasteKey)
    }

    static func migrateLegacyUserDefaultIfNeeded(in defaults: UserDefaults = .standard) {
        if let rawValue = defaults.string(forKey: userDefaultsKey),
           PasteMethod(rawValue: rawValue) != nil {
            return
        }

        setCurrent(defaults.bool(forKey: legacyAppleScriptPasteKey) ? .appleScript : .standard, in: defaults)
    }
}
