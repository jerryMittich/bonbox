import Foundation

/// The two kinds of cover, which run independently of each other.
enum CoverageKind: String, Codable, Hashable {
    /// Statutory warranty: a legal right against the seller.
    case statutory
    /// Voluntary guarantee, usually from the manufacturer.
    case guarantee

    var title: String {
        switch self {
        case .statutory: String(localized: "Legal warranty")
        case .guarantee: String(localized: "Guarantee")
        }
    }
}

struct Coverage: Identifiable, Hashable {
    var kind: CoverageKind
    var provider: String
    var start: Date
    /// Last covered day (start of day).
    var end: Date

    var id: CoverageKind { kind }

    /// 0 on the last day, negative once it is over.
    func daysLeft(on now: Date = .now, calendar: Calendar = .current) -> Int {
        Warranty.days(from: now, to: end, calendar: calendar)
    }

    /// Share of the period that is still ahead, 0...1.
    func remaining(on now: Date = .now, calendar: Calendar = .current) -> Double {
        let total = max(1, Warranty.days(from: start, to: end, calendar: calendar))
        return min(1, max(0, Double(daysLeft(on: now, calendar: calendar)) / Double(total)))
    }
}

enum CoverageStatus: Hashable {
    case active, soon, expired
}

/// Date rules for warranties. Pure functions, so they can be tested without a database.
enum Warranty {
    /// "Expiring soon" from this many days before the end.
    static let soonDays = 60
    /// During the first months a defect is presumed to have existed at delivery.
    static let presumptionMonths = 12
    /// Repairs under the legal warranty extend it once (Directive (EU) 2024/1799) …
    static let repairExtensionMonths = 12
    /// … for goods bought from this day on.
    static let repairRuleStart = DateComponents(year: 2026, month: 7, day: 31)

    static func days(from: Date, to: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day ?? 0
    }

    /// The period ends on the same day of the month, or on the month's last day if there is none.
    static func end(of start: Date, months: Int, calendar: Calendar = .current) -> Date {
        let day = calendar.startOfDay(for: start)
        return calendar.date(byAdding: .month, value: months, to: day) ?? day
    }

    static func repairExtends(purchase: Date, calendar: Calendar = .current) -> Bool {
        guard let start = calendar.date(from: repairRuleStart) else { return false }
        return calendar.startOfDay(for: purchase) >= start
    }

    static func status(daysLeft: Int) -> CoverageStatus {
        daysLeft < 0 ? .expired : (daysLeft <= soonDays ? .soon : .active)
    }
}

/// Value copy of a purchase. Views, reminders, export and widgets work with this instead of
/// the SwiftData model, which must not be read after it was deleted.
struct PurchaseInfo: Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var shop = ""
    var date = Date.now
    var price: Double?
    var currency = "EUR"
    /// Months of legal warranty, 0 for none (private sale).
    var statutoryMonths = 24
    /// Months of voluntary guarantee, 0 for none.
    var guaranteeMonths = 0
    var guarantor = ""
    var serial = ""
    var note = ""
    /// Repaired under the legal warranty.
    var repaired = false
    var defect = ""
    /// File names in PhotoStore.
    var photos: [String] = []

    func coverages(calendar: Calendar = .current) -> [Coverage] {
        let start = calendar.startOfDay(for: date)
        var result: [Coverage] = []
        if statutoryMonths > 0 {
            let extra = repaired && Warranty.repairExtends(purchase: date, calendar: calendar)
                ? Warranty.repairExtensionMonths : 0
            result.append(Coverage(kind: .statutory,
                                   provider: shop.isEmpty ? String(localized: "Seller") : shop,
                                   start: start,
                                   end: Warranty.end(of: start, months: statutoryMonths + extra, calendar: calendar)))
        }
        if guaranteeMonths > 0 {
            result.append(Coverage(kind: .guarantee,
                                   provider: guarantor.isEmpty ? String(localized: "Manufacturer") : guarantor,
                                   start: start,
                                   end: Warranty.end(of: start, months: guaranteeMonths, calendar: calendar)))
        }
        return result
    }

    /// The cover that lasts longest.
    func longest(calendar: Calendar = .current) -> Coverage? {
        coverages(calendar: calendar).max { $0.end < $1.end }
    }

    func status(on now: Date = .now, calendar: Calendar = .current) -> CoverageStatus {
        guard let cover = longest(calendar: calendar) else { return .expired }
        return Warranty.status(daysLeft: cover.daysLeft(on: now, calendar: calendar))
    }

    func matches(_ query: String) -> Bool {
        let words = query.split(separator: " ")
        let text = [name, shop, serial, guarantor, note].joined(separator: " ")
        return words.allSatisfy { text.localizedStandardContains($0) }
    }
}

extension Array where Element == PurchaseInfo {
    /// What ends next comes first; expired items follow, the most recent first.
    func sortedByUrgency(on now: Date = .now, calendar: Calendar = .current) -> [PurchaseInfo] {
        func days(_ info: PurchaseInfo) -> Int {
            info.longest(calendar: calendar)?.daysLeft(on: now, calendar: calendar) ?? Int.min
        }
        return map { ($0, days($0)) }.sorted { a, b in
            if (a.1 < 0) != (b.1 < 0) { return b.1 < 0 }
            if a.1 == b.1 { return a.0.name.localizedStandardCompare(b.0.name) == .orderedAscending }
            return a.1 < 0 ? a.1 > b.1 : a.1 < b.1
        }.map { $0.0 }
    }
}
