import XCTest
@testable import Bonbox

final class ReceiptParserTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func parse(_ rows: [String]) -> ReceiptParser.Result {
        ReceiptParser.parse(rows, now: date(2026, 12, 26), calendar: calendar)
    }

    func testGermanReceipt() {
        let result = parse(["Elektro Muster GmbH", "Beispielweg 1", "39100 Musterstadt", "Tel. 0123 456789", "KASSENBON",
                            "Akkuschrauber 18V   1 x   129,99 A", "Wasserkocher  39,50 € A", "Batterien AA 2 x 4,99 9,98 A",
                            "Zwischensumme 179,47", "SUMME EUR 179,47", "Visa 179,47", "MwSt 19% 28,65",
                            "28.11.2026 14:32 Bon 4711"])
        XCTAssertEqual(result.shop, "Elektro Muster GmbH")
        XCTAssertEqual(result.date, date(2026, 11, 28))
        XCTAssertEqual(result.items, [.init(name: "Akkuschrauber 18V", price: 129.99),
                                      .init(name: "Wasserkocher", price: 39.5),
                                      .init(name: "Batterien AA", price: 9.98)])
    }

    func testItalianReceipt() {
        let result = parse(["DOCUMENTO COMMERCIALE", "Casa Esempio Srl", "Via Prova 5", "Lavatrice X100  1.299,00", "Sconto -50,00",
                            "TOTALE COMPLESSIVO 1.249,00", "di cui IVA 225,23", "Pagamento elettronico 1.249,00", "05/03/26 10:12"])
        XCTAssertEqual(result.shop, "Casa Esempio Srl")
        XCTAssertEqual(result.date, date(2026, 3, 5))
        XCTAssertEqual(result.items, [.init(name: "Lavatrice X100", price: 1299)])
    }

    func testNumbersInTheNameStay() {
        XCTAssertEqual(parse(["Regal 80x120 240,00"]).items, [.init(name: "Regal 80x120", price: 240)])
        XCTAssertEqual(parse(["Laptop 15 1.099,00 €"]).items, [.init(name: "Laptop 15", price: 1099)])
    }

    func testArticleNumberIsDropped() {
        XCTAssertEqual(parse(["4006381333 Staubsauger 199,00"]).items, [.init(name: "Staubsauger", price: 199)])
    }

    func testDiscountsAndDepositsAreNoProducts() {
        XCTAssertTrue(parse(["Rabatt 10% -5,00", "Pfand 0,25", "Toaster Retoure -29,99", "Gutschein 10,00"]).items.isEmpty)
    }

    func testNamedDateWinsOverOthers() {
        XCTAssertEqual(parse(["Lieferung 01.12.2026", "Rechnungsdatum: 28.11.2026"]).date, date(2026, 11, 28))
        XCTAssertEqual(parse(["2026-10-05T12:00"]).date, date(2026, 10, 5))
    }

    func testImpossibleAndFutureDatesAreIgnored() {
        XCTAssertNil(parse(["31.02.2026", "01.01.2030", "12.34.56"]).date)
    }

    func testNothingReadable() {
        XCTAssertTrue(parse(["", "123", "--"]).isEmpty)
    }

    func testRowsJoinNameAndPrice() {
        func piece(_ text: String, x: Double, y: Double) -> ReceiptParser.Fragment {
            .init(text: text, box: CGRect(x: x, y: y, width: 0.2, height: 0.03))
        }
        let rows = ReceiptParser.rows(from: [piece("39,50", x: 0.7, y: 0.252), piece("Toaster", x: 0.1, y: 0.2),
                                             piece("29,99", x: 0.7, y: 0.195), piece("Kettle", x: 0.1, y: 0.25)])
        XCTAssertEqual(rows, ["Toaster 29,99", "Kettle 39,50"])
    }

    /// The whole way: draw a receipt, recognise the text, parse it.
    func testRecognisesADrawnReceipt() async {
        let rows = await TextRecognizer.rows(in: [PhotoStore.prepared(DemoMode.receiptImage(now: date(2026, 11, 28)))])
        let result = parse(rows)
        XCTAssertEqual(result.shop, "Elektro Muster", rows.joined(separator: " | "))
        XCTAssertEqual(result.items.map(\.price), [129.99, 39.5, 4.99], rows.joined(separator: " | "))
        XCTAssertNotNil(result.date, rows.joined(separator: " | "))
    }
}
