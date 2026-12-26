import Foundation

enum Formatters {
    /// "31.01.2027" in the device's format.
    static func date(_ date: Date) -> String {
        date.formatted(.dateTime.day(.twoDigits).month(.twoDigits).year())
    }

    static func price(_ value: Double, currency: String) -> String {
        value.formatted(.currency(code: currency))
    }

    /// "36 days left", "23 months left", "2 years, 8 mo. left".
    static func remaining(until end: Date, on now: Date = .now, calendar: Calendar = .current) -> String {
        let days = Warranty.days(from: now, to: end, calendar: calendar)
        if days < 0 { return String(localized: "Expired") }
        if days == 0 { return String(localized: "Last day today") }
        if days == 1 { return String(localized: "1 day left") }
        if days < 90 { return String(localized: "\(days) days left") }
        let months = calendar.dateComponents([.month], from: calendar.startOfDay(for: now), to: end).month ?? 0
        if months < 24 { return String(localized: "\(months) months left") }
        let years = months / 12, rest = months % 12
        return rest == 0 ? String(localized: "\(years) years left")
                         : String(localized: "\(years) years, \(rest) mo. left")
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
        return value.formatted(.number.precision(.fractionLength(2)).grouping(.never))
    }
}
