import Foundation

enum CSVExporter {
    static func csv(_ purchases: [PurchaseInfo]) -> String {
        let header = [L("Product"), L("Shop"), L("Bought on"),
                      L("Price"), L("Currency"),
                      L("Legal warranty until"), L("Guarantee until"),
                      L("Guarantor"), L("Serial or order number"), L("Note")]
        let rows = purchases.sorted { $0.date > $1.date }.map { purchase -> [String] in
            let covers = purchase.coverages()
            func end(_ kind: CoverageKind) -> String {
                covers.first { $0.kind == kind }.map { Formatters.date($0.end) } ?? ""
            }
            return [purchase.name, purchase.shop, Formatters.date(purchase.date), Formatters.editable(purchase.price),
                    purchase.price == nil ? "" : purchase.currency, end(.statutory), end(.guarantee),
                    purchase.guarantor, purchase.serial, purchase.note]
        }
        return ([header] + rows).map { $0.map(field).joined(separator: ";") }.joined(separator: "\r\n") + "\r\n"
    }

    static func export(_ purchases: [PurchaseInfo]) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Bonbox.csv")
        // The byte order mark makes Excel read umlauts correctly.
        try Data(("\u{FEFF}" + csv(purchases)).utf8).write(to: url, options: .atomic)
        return url
    }

    private static func field(_ value: String) -> String {
        // A leading =, +, - or @ would run as a formula in spreadsheet apps.
        let safe = value.first.map { "=+-@".contains($0) } == true ? "'" + value : value
        guard safe.contains(where: { $0 == ";" || $0 == "\"" || $0.isNewline }) else { return safe }
        return "\"" + safe.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
