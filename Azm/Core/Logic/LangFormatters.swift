import Foundation

/// Date formatters and the Gregorian calendar, cached per interface language. A formatter made
/// once in a `static let` keeps the language it was born with; these follow a switch in Settings.
enum LangFormatters {
    private static var cache: [String: DateFormatter] = [:]
    private static var calendars: [String: Calendar] = [:]

    private static var localeID: String { Lang.current == .ar ? "ar_SA@numbers=latn" : "en_US" }

    /// Gregorian dates in the current language, Western digits in both.
    static func date(_ format: String) -> DateFormatter {
        let key = "\(localeID)|\(format)"
        if let f = cache[key] { return f }
        let f = DateFormatter()
        f.calendar = gregorian
        f.locale = Locale(identifier: localeID)
        f.dateFormat = format
        cache[key] = f
        return f
    }

    static var gregorian: Calendar {
        if let c = calendars[localeID] { return c }
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: localeID)
        calendars[localeID] = c
        return c
    }
}
