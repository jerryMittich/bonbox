import CoreGraphics
import Foundation

/// Finds shop, date and products in the text of a receipt. Works on plain values, so it can
/// be tested without a camera. It only suggests; the user checks everything before saving.
enum ReceiptParser {
    /// A piece of recognised text. `box` is normalised with the origin at the top left.
    struct Fragment {
        var text: String
        var box: CGRect
    }

    struct Item: Hashable {
        var name: String
        var price: Double
    }

    struct Result: Equatable {
        var shop: String?
        var date: Date?
        var items: [Item] = []

        var isEmpty: Bool { shop == nil && date == nil && items.isEmpty }
    }

    /// Text recognition returns name and price of a line separately. Puts pieces at the same
    /// height back into one row, from left to right.
    static func rows(from fragments: [Fragment]) -> [String] {
        var rows: [[Fragment]] = []
        for fragment in fragments.sorted(by: { $0.box.midY < $1.box.midY }) {
            if let last = rows.last {
                let middle = last.map(\.box.midY).reduce(0, +) / CGFloat(last.count)
                let height = min(last.map(\.box.height).min() ?? 0, fragment.box.height)
                if abs(fragment.box.midY - middle) < height * 0.6 {
                    rows[rows.count - 1].append(fragment)
                    continue
                }
            }
            rows.append([fragment])
        }
        return rows.map { row in
            row.sorted { $0.box.minX < $1.box.minX }.map(\.text).joined(separator: " ")
        }
    }

    static func parse(_ rows: [String], now: Date = .now, calendar: Calendar = .current) -> Result {
        Result(shop: shop(in: rows), date: date(in: rows, now: now, calendar: calendar), items: items(in: rows))
    }

    // MARK: Shop

    private static let headerNoise = ["kassenbon", "kassenbeleg", "rechnung", "beleg", "quittung", "willkommen",
                                      "vielen dank", "scontrino", "documento", "ricevuta", "fattura", "receipt",
                                      "invoice", "welcome", "www.", "http", "tel.", "tel:", "telefon", "ust-", "p.iva", "p. iva",
                                      "partita iva", "datum", "kopie", "seite"]

    /// The first line with a real word near the top that isn't an address or a heading.
    private static func shop(in rows: [String]) -> String? {
        for row in rows.prefix(6) {
            let text = row.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
            let lower = text.lowercased()
            guard text.filter(\.isLetter).count >= 3,
                  text.count <= 40,
                  text.filter(\.isNumber).count < 3,
                  !headerNoise.contains(where: { lower.hasPrefix($0) }) else { continue }
            return text
        }
        return nil
    }

    // MARK: Date

    private static let dayFirst = try! NSRegularExpression(pattern: #"(?<!\d)(\d{1,2})\s?[./-]\s?(\d{1,2})\s?[./-]\s?(\d{4}|\d{2})(?!\d)"#)
    private static let yearFirst = try! NSRegularExpression(pattern: #"(?<!\d)(\d{4})-(\d{2})-(\d{2})(?!\d)"#)
    private static let dateWords = ["datum", "data", "date", "kaufdatum"]

    /// European receipts write day before month. Lines naming the date win over the others.
    private static func date(in rows: [String], now: Date, calendar: Calendar) -> Date? {
        func hasDateWord(_ row: String) -> Bool {
            let lower = row.lowercased()
            return dateWords.contains { lower.contains($0) }
        }
        for row in rows.filter(hasDateWord) + rows.filter({ !hasDateWord($0) }) {
            for (expression, order) in [(yearFirst, [1, 2, 3]), (dayFirst, [3, 2, 1])] {
                for match in expression.matches(in: row, range: NSRange(row.startIndex..., in: row)) {
                    let parts = order.compactMap { group in
                        Range(match.range(at: group), in: row).flatMap { Int(row[$0]) }
                    }
                    guard parts.count == 3 else { continue }
                    let year = parts[0] < 100 ? 2000 + parts[0] : parts[0]
                    let components = DateComponents(year: year, month: parts[1], day: parts[2])
                    guard components.isValidDate(in: calendar),
                          let date = calendar.date(from: components),
                          date <= now,
                          year >= calendar.component(.year, from: now) - 30 else { continue }
                    return date
                }
            }
        }
        return nil
    }

    // MARK: Products

    /// "Akkuschrauber 18V   1 x   129,99 € A": name, then an amount with two decimals at the end.
    private static let priced = try! NSRegularExpression(
        pattern: #"^(.*?)\s*(?:€|EUR)?\s*(-?\s?\d{1,3}(?:[.,]\d{3})+[.,]\d{2}|-?\s?\d+[.,]\s?\d{2})(\s?-)?\s*(?:€|EUR|EURO)?\s*[A-Z*]?\d?%?$"#,
        options: [.caseInsensitive])

    private static let totals = ["summe", "gesamt", "gesamtbetrag", "endbetrag", "zu zahlen", "total", "totale",
                                 "importo", "amount due", "rechnungsbetrag"]
    private static let otherLines = ["zwischensumme", "subtotal", "subtotale", "mwst", "ust", "steuer", "netto", "brutto", "iva",
                                     "vat", "tax", "contanti", "cash", "rückgeld", "resto", "change", "gegeben",
                                     "visa", "mastercard", "maestro", "girocard", "ec",
                                     "paypal", "bancomat", "pagamento", "pagato", "kartenzahlung", "rabatt", "sconto", "discount",
                                     "pfand", "coupon", "gutschein", "betrag", "versand", "einzelpreis"]

    private static func items(in rows: [String]) -> [Item] {
        var result: [Item] = []
        for row in rows {
            let text = row.trimmingCharacters(in: .whitespacesAndNewlines)
            let words = Set(text.lowercased().components(separatedBy: CharacterSet.letters.inverted).filter { !$0.isEmpty })
            let lower = text.lowercased()
            // Everything after the total is payment and tax. A total above the products is a heading.
            if !result.isEmpty, totals.contains(where: { $0.contains(" ") ? lower.contains($0) : words.contains($0) }) { break }
            guard !otherLines.contains(where: { words.contains($0) }),
                  !totals.contains(where: { $0.contains(" ") ? lower.contains($0) : words.contains($0) }),
                  let match = priced.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  let nameRange = Range(match.range(at: 1), in: text),
                  let priceRange = Range(match.range(at: 2), in: text),
                  match.range(at: 3).location == NSNotFound,
                  !text[priceRange].hasPrefix("-"),
                  let price = Formatters.amount(from: String(text[priceRange])), price > 0 else { continue }
            let name = clean(String(text[nameRange]))
            guard name.filter(\.isLetter).count >= 3 else { continue }
            result.append(Item(name: name, price: price))
        }
        return result
    }

    private static let quantity = try! NSRegularExpression(
        pattern: #"\s+\d+\s?(?:x|stk\.?|pz\.?|st\.?)?\s*(?:[x*]\s*\d+[.,]\d{2})?$|^\d+\s?x\s+|^\d{5,}\s+"#,
        options: [.caseInsensitive])

    /// Drops article numbers in front, and quantity and unit price at the end.
    private static func clean(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        // "Laptop 15" keeps its number: only strip a trailing one that is a quantity ("1 x", "2 Stk").
        let stripped = quantity.matches(in: trimmed, range: range).reversed().reduce(into: trimmed) { text, match in
            guard let found = Range(match.range, in: text) else { return }
            let piece = text[found].trimmingCharacters(in: .whitespaces)
            if piece.allSatisfy(\.isNumber), found.upperBound == text.endIndex { return }
            text.removeSubrange(found)
        }
        return stripped.trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "*#:;.,-€")))
    }
}
