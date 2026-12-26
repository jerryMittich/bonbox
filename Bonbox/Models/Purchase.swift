import Foundation
import SwiftData

/// One bought product. Several products from one receipt share the same photo files.
@Model
final class Purchase {
    var id: UUID = UUID()
    var name: String = ""
    var shop: String = ""
    /// Day of purchase or delivery, stored at noon so a change of time zone doesn't move it.
    var date: Date = Date.now
    var price: Double? = nil
    var currency: String = "EUR"
    var statutoryMonths: Int = 24
    var guaranteeMonths: Int = 0
    var guarantor: String = ""
    var serial: String = ""
    var note: String = ""
    var repaired: Bool = false
    var defect: String = ""
    var photos: [String] = []
    var createdAt: Date = Date.now

    init(_ info: PurchaseInfo) {
        id = info.id
        createdAt = .now
        apply(info)
    }

    /// Takes over every value except the id.
    func apply(_ info: PurchaseInfo) {
        name = info.name
        shop = info.shop
        date = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: info.date) ?? info.date
        price = info.price
        currency = info.currency
        statutoryMonths = info.statutoryMonths
        guaranteeMonths = info.guaranteeMonths
        guarantor = info.guarantor
        serial = info.serial
        note = info.note
        repaired = info.repaired
        defect = info.defect
        photos = info.photos
    }

    var info: PurchaseInfo {
        PurchaseInfo(id: id, name: name, shop: shop, date: date, price: price, currency: currency,
                     statutoryMonths: statutoryMonths, guaranteeMonths: guaranteeMonths,
                     guarantor: guarantor, serial: serial, note: note, repaired: repaired,
                     defect: defect, photos: photos)
    }
}
