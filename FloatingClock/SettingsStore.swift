import SwiftUI
import UIKit

/// 使用者設定，存於 UserDefaults，下次開啟自動還原。
final class SettingsStore: ObservableObject {
    @Published var use24Hour: Bool {
        didSet { UserDefaults.standard.set(use24Hour, forKey: Keys.use24Hour) }
    }
    @Published var showSeconds: Bool {
        didSet { UserDefaults.standard.set(showSeconds, forKey: Keys.showSeconds) }
    }
    @Published var accent: AccentColor {
        didSet { UserDefaults.standard.set(accent.rawValue, forKey: Keys.accent) }
    }

    init() {
        let defaults = UserDefaults.standard
        // 預設：24 小時制、顯示秒數、青色（與網頁版小窗一致）
        self.use24Hour = defaults.object(forKey: Keys.use24Hour) as? Bool ?? true
        self.showSeconds = defaults.object(forKey: Keys.showSeconds) as? Bool ?? true
        self.accent = AccentColor(rawValue: defaults.string(forKey: Keys.accent) ?? "") ?? .cyan
    }

    private enum Keys {
        static let use24Hour = "use24Hour"
        static let showSeconds = "showSeconds"
        static let accent = "accentColor"
    }

    /// 目前設定的快照，供 PiP 繪製執行緒讀取，避免跨執行緒存取 ObservableObject。
    var snapshot: ClockStyle {
        ClockStyle(use24Hour: use24Hour, showSeconds: showSeconds, accent: accent)
    }
}

struct ClockStyle {
    var use24Hour: Bool
    var showSeconds: Bool
    var accent: AccentColor
}

enum AccentColor: String, CaseIterable, Identifiable {
    case cyan
    case green
    case pink
    case yellow
    case purple
    case white

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cyan: return "青色"
        case .green: return "綠色"
        case .pink: return "粉紅色"
        case .yellow: return "黃色"
        case .purple: return "紫色"
        case .white: return "白色"
        }
    }

    var uiColor: UIColor {
        switch self {
        case .cyan: return UIColor(red: 0.10, green: 0.85, blue: 0.95, alpha: 1)
        case .green: return UIColor(red: 0.25, green: 0.90, blue: 0.45, alpha: 1)
        case .pink: return UIColor(red: 1.00, green: 0.40, blue: 0.65, alpha: 1)
        case .yellow: return UIColor(red: 1.00, green: 0.80, blue: 0.15, alpha: 1)
        case .purple: return UIColor(red: 0.65, green: 0.50, blue: 1.00, alpha: 1)
        case .white: return .white
        }
    }

    var color: Color { Color(uiColor) }
}
