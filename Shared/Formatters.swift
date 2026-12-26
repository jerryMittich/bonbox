import Foundation

enum Formatters {
    /// "31.01.2027" in the device's format.
    static func date(_ date: Date) -> String {
        date.formatted(.dateTime.day(.twoDigits).month(.twoDigits).year().locale(AppLanguage.current.locale))
    }

    static func price(_ value: Double, currency: String) -> String {
        value.formatted(.currency(code: currency).locale(AppLanguage.current.locale))
    }

    /// "36 days left", "23 months left", "2 years, 8 mo. left".
    static func remaining(until end: Date, on now: Date = .now, calendar: Calendar = .current) -> String {
        let days = Warranty.days(from: now, to: end, calendar: calendar)
        if days < 0 { return L("Expired") }
        if days == 0 { return L("Last day today") }
        if days == 1 { return L("1 day left") }
        if days < 90 { return L("\(days) days left") }
        let months = calendar.dateComponents([.month], from: calendar.startOfDay(for: now), to: end).month ?? 0
        if months < 24 { return L("\(months) months left") }
        let years = months / 12, rest = months % 12
        return rest == 0 ? L("\(years) years left")
                         : L("\(years) years, \(rest) mo. left")
    }

    /// Reads a typed or scanned amount: "1.299,99", "1,299.99", "49,9", "€ 20". Nil if it is no amount.
    static func amount(from text: String) -> Double? {
        var digits = text.filter { $0.isNumber || $0 == "," || $0 == "." }
        guard digits.contains(where: \.isNumber) else { return nil }
        // The last separator is the decimal one, unless exactly three digits follow it ("1.299").
        if let last = digits.lastIndex(where: { $0 == "," || $0 == "." }) {
            let decimals = digits.distance(from: last, to: digits.endIndex) - 1
            let whole = String(digits[..<last]).filter(\.isNumber)
            let fraction = String(digits[digits.index(after: last)...])
            digits = decimals == 3 ? whole + fraction : whole + "." + fraction
        }
        return Double(digits.hasSuffix(".") ? String(digits.dropLast()) : digits)
    }

    /// Amount as shown in a text field, with the device's decimal separator.
    static func editable(_ value: Double?) -> String {
        guard let value else { return "" }
        return value.formatted(.number.precision(.fractionLength(2)).grouping(.never).locale(AppLanguage.current.locale))
    }
}
