import Foundation

/// Formatting with Western digits in both languages (house rule).
enum Fmt {
    /// 60 → "60", 62.5 → "62.5", 1.25 → "1.25".
    static func kg(_ v: Double) -> String {
        if v.truncatingRemainder(dividingBy: 1) == 0 { return num(v, 0) }
        if (v * 10).truncatingRemainder(dividingBy: 1) == 0 { return num(v, 1) }
        return num(v, 2)
    }

    /// The Arabic noun after a number: 3 to 10 take the plural, everything else the singular form.
    static func noun(_ n: Int, few: String, many: String) -> String { (3...10).contains(n) ? few : many }
    static func counted(_ n: Int, few: String, many: String) -> String { "\(n) \(noun(n, few: few, many: many))" }

    static func clock(_ seconds: Int) -> String { String(format: "%d:%02d", seconds / 60, seconds % 60) }

    /// "1h 15m" / "1 س 15 د".
    static func hm(_ minutes: Int) -> String {
        let h = minutes / 60, m = minutes % 60
        if h == 0 { return T("\(m) د", "\(m)m") }
        return T("\(h) س \(m) د", "\(h)h \(m)m")
    }

    /// Short weekday letters, Sunday first. Arabic uses the calendar initials.
    static var weekdayLetters: [String] {
        isAR ? ["ح", "ن", "ث", "ر", "خ", "ج", "س"] : ["S", "M", "T", "W", "T", "F", "S"]
    }

    static func weekdayName(_ weekday: Int) -> String {
        let ar = ["الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"]
        let en = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        let i = max(0, min(6, weekday - 1))
        return T(ar[i], en[i])
    }

    static func monthDay(_ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.month, .day], from: date)
        let ar = ["يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو", "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"]
        let en = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let m = (c.month ?? 1) - 1, d = c.day ?? 1
        return T("\(d) \(ar[m])", "\(en[m]) \(d)")
    }
}
