import Foundation
import Observation

/// The languages of the game, each with its own name.
enum Language: String, CaseIterable {
    case vi, en
    case chinese = "zh-Hans"
    case ja, ko, th, id
    case es
    case portuguese = "pt-BR"
    case fr

    var name: String {
        switch self {
        case .vi: "Tiếng Việt"
        case .en: "English"
        case .chinese: "简体中文"
        case .ja: "日本語"
        case .ko: "한국어"
        case .th: "ไทย"
        case .id: "Indonesia"
        case .es: "Español"
        case .portuguese: "Português"
        case .fr: "Français"
        }
    }
}

/// Every visible word, from Localizable.xcstrings. The language can change
/// while the game runs: a view that called `tr` draws itself again.
@MainActor @Observable
final class Strings {
    static let shared = Strings()

    private(set) var language: Language
    @ObservationIgnored fileprivate var bundle: Bundle
    fileprivate(set) var locale: Locale

    private init() {
        // iOS picked it from the phone's languages, or from the language set for
        // this app in the Settings app.
        let code = Bundle.main.preferredLocalizations.first ?? ""
        language = Language(rawValue: code) ?? .en
        (bundle, locale) = Self.load(Language(rawValue: code) ?? .en)
    }

    private static func load(_ language: Language) -> (Bundle, Locale) {
        let path = Bundle.main.path(forResource: language.rawValue, ofType: "lproj")
        return (path.flatMap(Bundle.init) ?? .main, Locale(identifier: language.rawValue))
    }

    /// iOS keeps the choice under the same key as its own per-app setting, so
    /// both always agree.
    func choose(_ new: Language) {
        guard new != language else { return }
        UserDefaults.standard.set([new.rawValue], forKey: "AppleLanguages")
        (bundle, locale) = Self.load(new)
        language = new
    }

    /// How many lines each voice has for each cause, such as "loc.near": 3.
    func tauntCounts() -> [String: Int] {
        guard let path = bundle.path(forResource: "Localizable", ofType: "strings"),
            let table = NSDictionary(contentsOfFile: path) as? [String: Any]
        else { return [:] }
        var counts: [String: Int] = [:]
        for key in table.keys where key.hasPrefix("taunt.") {
            let parts = key.split(separator: ".")
            if parts.count == 4 { counts["\(parts[1]).\(parts[2])", default: 0] += 1 }
        }
        return counts
    }
}

/// The text for a key, with numbers and names filled in.
@MainActor
func tr(_ key: String, _ values: any CVarArg...) -> String {
    let strings = Strings.shared
    // Read, so SwiftUI knows that this view depends on it.
    _ = strings.language
    let text = strings.bundle.localizedString(forKey: key, value: nil, table: nil)
    return values.isEmpty ? text : String(format: text, locale: strings.locale, arguments: values)
}

extension Double {
    /// "12,3" or "12.3".
    @MainActor var tenths: String {
        _ = Strings.shared.language
        return formatted(.number.precision(.fractionLength(1)).locale(Strings.shared.locale))
    }
}

extension Int {
    /// "1.250" or "1,250".
    @MainActor var grouped: String {
        _ = Strings.shared.language
        return formatted(.number.locale(Strings.shared.locale))
    }
}
