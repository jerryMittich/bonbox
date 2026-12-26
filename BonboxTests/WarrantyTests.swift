import SwiftData
import XCTest
@testable import Bonbox

final class WarrantyTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    func testPeriodEndsOnTheSameDay() {
        XCTAssertEqual(Warranty.end(of: date(2026, 11, 28, 12), months: 24, calendar: calendar), date(2028, 11, 28))
    }

    func testPeriodEndsOnTheLastDayOfAShorterMonth() {
        XCTAssertEqual(Warranty.end(of: date(2026, 8, 31), months: 6, calendar: calendar), date(2027, 2, 28))
        XCTAssertEqual(Warranty.end(of: date(2024, 2, 29), months: 24, calendar: calendar), date(2026, 2, 28))
    }

    func testDaysLeftIgnoreTimeAndDaylightSaving() {
        XCTAssertEqual(Warranty.days(from: date(2026, 3, 28, 23), to: date(2026, 3, 30, 1), calendar: calendar), 2)
        XCTAssertEqual(Warranty.days(from: date(2026, 10, 24, 1), to: date(2026, 10, 26), calendar: calendar), 2)
    }

    func testStatusBoundaries() {
        XCTAssertEqual(Warranty.status(daysLeft: -1), .expired)
        XCTAssertEqual(Warranty.status(daysLeft: 0), .soon)
        XCTAssertEqual(Warranty.status(daysLeft: 60), .soon)
        XCTAssertEqual(Warranty.status(daysLeft: 61), .active)
    }

    func testRepairExtendsOnlyNewerPurchases() {
        var info = PurchaseInfo(name: "Laptop", date: date(2026, 7, 31), repaired: true)
        XCTAssertEqual(info.coverages(calendar: calendar).first?.end, date(2029, 7, 31))
        info.date = date(2026, 7, 30)
        XCTAssertEqual(info.coverages(calendar: calendar).first?.end, date(2028, 7, 30))
    }

    func testRepairDoesNotExtendTheGuarantee() {
        let info = PurchaseInfo(date: date(2026, 9, 1), guaranteeMonths: 36, repaired: true)
        XCTAssertEqual(info.coverages(calendar: calendar).map(\.end), [date(2029, 9, 1), date(2029, 9, 1)])
    }

    func testPrivateSaleHasNoCover() {
        let info = PurchaseInfo(date: date(2026, 9, 1), statutoryMonths: 0)
        XCTAssertTrue(info.coverages(calendar: calendar).isEmpty)
        XCTAssertEqual(info.status(on: date(2026, 9, 2), calendar: calendar), .expired)
    }

    func testSortingPutsNextToEndFirstAndExpiredLast() {
        let now = date(2026, 12, 26)
        let infos = [PurchaseInfo(name: "old", date: date(2020, 1, 1)), PurchaseInfo(name: "new", date: date(2026, 12, 1)),
                     PurchaseInfo(name: "just over", date: date(2024, 12, 1)), PurchaseInfo(name: "soon", date: date(2025, 1, 31)),
                     PurchaseInfo(name: "none", date: now, statutoryMonths: 0)]
        XCTAssertEqual(infos.sortedByUrgency(on: now, calendar: calendar).map(\.name),
                       ["soon", "new", "just over", "old", "none"])
    }

    // MARK: Reminders

    func testRemindersForBothPeriodsAndNoneInThePast() {
        let now = date(2026, 12, 26)
        let info = PurchaseInfo(name: "A", date: date(2025, 1, 10), guaranteeMonths: 36)
        let reminders = ReminderPlan.reminders(for: [info], leadDays: 30, now: now, calendar: calendar)
        // The legal warranty ends on 10 Jan 2027: its 30-day reminder is already over.
        XCTAssertEqual(reminders.map(\.fireDate), [date(2027, 1, 7, 10), date(2027, 12, 11, 10), date(2028, 1, 7, 10)])
        XCTAssertEqual(Set(reminders.map(\.id)).count, 3)
    }

    func testRemindersStayBelowTheSystemLimit() {
        let infos = (0..<80).map { PurchaseInfo(name: "\($0)", date: date(2026, 1, 1 + $0 % 28)) }
        let reminders = ReminderPlan.reminders(for: infos, leadDays: 30, now: date(2026, 12, 26), calendar: calendar)
        XCTAssertEqual(reminders.count, ReminderPlan.limit)
        XCTAssertEqual(reminders.map(\.fireDate), reminders.map(\.fireDate).sorted())
    }

    // MARK: Claim

    func testClaimInTheFirstYear() {
        let claim = Claim(purchase: PurchaseInfo(date: date(2026, 2, 1)), now: date(2027, 2, 1), calendar: calendar)
        XCTAssertNotNil(claim.statutory)
        XCTAssertNil(claim.guarantee)
        XCTAssertTrue(claim.isPresumed)
    }

    func testClaimAfterTheFirstYear() {
        let claim = Claim(purchase: PurchaseInfo(date: date(2026, 2, 1)), now: date(2027, 2, 2), calendar: calendar)
        XCTAssertNotNil(claim.statutory)
        XCTAssertFalse(claim.isPresumed)
    }

    func testClaimWithOnlyTheGuaranteeLeft() {
        let info = PurchaseInfo(date: date(2023, 2, 1), guaranteeMonths: 60)
        let claim = Claim(purchase: info, now: date(2026, 12, 26), calendar: calendar)
        XCTAssertNil(claim.statutory)
        XCTAssertNotNil(claim.guarantee)
    }

    func testLetterContainsTheFacts() {
        let info = PurchaseInfo(name: "Drill", shop: "Shop X", date: date(2026, 11, 28), price: 129.99, serial: "SN-1")
        let letter = Claim(purchase: info, now: date(2026, 12, 26), calendar: calendar)
            .letter(defect: "Battery dead", wish: .repair, sender: "Alex Example")
        for part in ["Drill", "SN-1", "Battery dead", "Alex Example"] { XCTAssertTrue(letter.contains(part), part) }
    }

    // MARK: Amounts and export

    func testAmounts() {
        XCTAssertEqual(Formatters.amount(from: "129,99"), 129.99)
        XCTAssertEqual(Formatters.amount(from: "1.299,99 €"), 1299.99)
        XCTAssertEqual(Formatters.amount(from: "1,299.99"), 1299.99)
        XCTAssertEqual(Formatters.amount(from: "1.299"), 1299)
        XCTAssertEqual(Formatters.amount(from: "49.9"), 49.9)
        XCTAssertEqual(Formatters.amount(from: "20"), 20)
        XCTAssertEqual(Formatters.amount(from: "20,"), 20)
        XCTAssertNil(Formatters.amount(from: "abc"))
        XCTAssertNil(Formatters.amount(from: ""))
    }

    func testEditableAmountCanBeReadBack() {
        for value in [0.5, 39.5, 129.99, 1299.99, 12000] {
            XCTAssertEqual(Formatters.amount(from: Formatters.editable(value)), value)
        }
    }

    func testCSVQuotesAndNeutralisesFormulas() {
        let csv = CSVExporter.csv([PurchaseInfo(name: "TV; \"big\"", shop: "=1+1", date: date(2026, 1, 1))])
        XCTAssertTrue(csv.contains("\"TV; \"\"big\"\"\";'=1+1;"), csv)
    }

    // MARK: Language

    func testChosenLanguageAppliesAtOnce() {
        let before = AppLanguage.current
        defer { LanguageStore.shared.current = before }
        let days = 5
        for (language, receipts, left) in [(AppLanguage.de, "Bons", "Noch 5 Tage"), (.it, "Scontrini", "Ancora 5 giorni"),
                                           (.en, "Receipts", "5 days left")] {
            LanguageStore.shared.current = language
            XCTAssertEqual(L("Receipts"), receipts)
            XCTAssertEqual(L("\(days) days left"), left)
            XCTAssertEqual(language.locale.language.languageCode?.identifier, language.rawValue)
        }
    }

    func testWidgetLearnsTheLanguage() throws {
        let snapshot = WidgetSnapshot(items: [], language: .it)
        XCTAssertEqual(try JSONDecoder().decode(WidgetSnapshot.self, from: JSONEncoder().encode(snapshot)), snapshot)
        // Written by a version without a language.
        XCTAssertNil(try JSONDecoder().decode(WidgetSnapshot.self, from: Data(#"{"items":[]}"#.utf8)).language)
    }

    // MARK: Storage

    @MainActor
    func testSharedPictureIsDeletedWithTheLastProduct() throws {
        let container = try ModelContainer(for: Purchase.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let image = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10)).image { $0.fill(CGRect(x: 0, y: 0, width: 5, height: 5)) }
        let photo = try PhotoStore.save(image)
        let a = PurchaseInfo(name: "A", photos: [photo]), b = PurchaseInfo(name: "B", photos: [photo])
        try Library.save([a, b], in: context)
        XCTAssertEqual(Library.all(in: context).count, 2)

        try Library.delete(a.id, in: context)
        XCTAssertTrue(FileManager.default.fileExists(atPath: PhotoStore.url(photo).path))
        try Library.delete(b.id, in: context)
        XCTAssertFalse(FileManager.default.fileExists(atPath: PhotoStore.url(photo).path))
    }

    @MainActor
    func testEditingKeepsOneEntry() throws {
        let container = try ModelContainer(for: Purchase.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        var info = PurchaseInfo(name: "A")
        try Library.save([info], in: container.mainContext)
        info.name = "B"
        try Library.save([info], in: container.mainContext)
        XCTAssertEqual(Library.all(in: container.mainContext).map(\.name), ["B"])
    }
}
