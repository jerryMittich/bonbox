import Foundation

enum ClaimWish: String, CaseIterable, Identifiable {
    case repair, replacement
    var id: String { rawValue }

    var title: String {
        switch self {
        case .repair: L("Repair")
        case .replacement: L("Replacement")
        }
    }
}

/// What to do when something breaks, and the letter for it.
struct Claim {
    var purchase: PurchaseInfo
    var now: Date = .now
    var calendar: Calendar = .current

    var statutory: Coverage? { active(.statutory) }
    var guarantee: Coverage? { active(.guarantee) }

    private func active(_ kind: CoverageKind) -> Coverage? {
        purchase.coverages(calendar: calendar).first { $0.kind == kind && $0.daysLeft(on: now, calendar: calendar) >= 0 }
    }

    /// Until this day the seller has to prove that the product was fine at delivery.
    var presumptionEnd: Date {
        Warranty.end(of: purchase.date, months: Warranty.presumptionMonths, calendar: calendar)
    }

    var isPresumed: Bool { Warranty.days(from: now, to: presumptionEnd, calendar: calendar) >= 0 }

    struct Advice: Identifiable, Hashable {
        var title: String
        var text: String
        var symbol: String
        var id: String { title }
    }

    var advice: [Advice] {
        var result: [Advice] = []
        if let statutory {
            result.append(Advice(title: L("Go to the seller first: \(statutory.provider)"),
                                 text: L("They must repair or replace it free of charge. You choose, unless your choice is unreasonably expensive."),
                                 symbol: "storefront"))
            result.append(isPresumed
                ? Advice(title: L("You don't have to prove anything"),
                         text: L("Until \(Formatters.date(presumptionEnd)) the law presumes that the defect was there from the start."),
                         symbol: "checkmark.shield")
                : Advice(title: L("The first year is over"),
                         text: L("The seller may now ask you to show that the defect was already there at purchase."),
                         symbol: "exclamationmark.shield"))
            if !purchase.repaired, Warranty.repairExtends(purchase: purchase.date, calendar: calendar) {
                result.append(Advice(title: L("A repair gives you 12 more months"),
                                     text: L("If you choose a repair, the legal warranty is extended once. Afterwards turn on \"Repaired under warranty\" for this product."),
                                     symbol: "wrench.and.screwdriver"))
            }
        }
        if let guarantee {
            result.append(Advice(title: L("Use the guarantee from \(guarantee.provider)"),
                                 text: L("It runs until \(Formatters.date(guarantee.end)). What it covers is in the guarantee terms."),
                                 symbol: "seal"))
        }
        if result.isEmpty {
            result.append(Advice(title: L("All periods are over"),
                                 text: L("Ask for goodwill anyway, especially soon after the end. For some appliances the manufacturer still has to offer a repair."),
                                 symbol: "hand.raised"))
        }
        return result
    }

    var subject: String {
        L("Complaint: \(purchase.name), bought on \(Formatters.date(purchase.date))")
    }

    func letter(defect: String, wish: ClaimWish, sender: String) -> String {
        let deadline = Formatters.date(calendar.date(byAdding: .day, value: 14, to: now) ?? now)
        let bought = Formatters.date(purchase.date)
        // The letter goes to the seller while the legal warranty runs, otherwise it names the shop.
        let opening = statutory != nil
            ? L("On \(bought) I bought the following product from you:")
            : purchase.shop.isEmpty ? L("On \(bought) I bought the following product:")
            : L("On \(bought) I bought the following product at \(purchase.shop):")

        var product = purchase.name
        if let price = purchase.price { product += ", " + Formatters.price(price, currency: purchase.currency) }
        if !purchase.serial.isEmpty { product += "\n" + L("Serial or order number: \(purchase.serial)") }

        let request: String
        if statutory != nil {
            request = wish == .repair
                ? L("I am claiming my rights under the legal warranty and ask you to repair it free of charge by \(deadline).")
                : L("I am claiming my rights under the legal warranty and ask you to replace it with a faultless product by \(deadline).")
        } else if let guarantee {
            request = wish == .repair
                ? L("The product is under guarantee until \(Formatters.date(guarantee.end)). Please repair it under the guarantee terms and reply by \(deadline).")
                : L("The product is under guarantee until \(Formatters.date(guarantee.end)). Please replace it under the guarantee terms and reply by \(deadline).")
        } else {
            request = wish == .repair
                ? L("The warranty period is over. I would still like to ask you for a repair as a gesture of goodwill.")
                : L("The warranty period is over. I would still like to ask you for a replacement as a gesture of goodwill.")
        }

        let trimmed = defect.trimmingCharacters(in: .whitespacesAndNewlines)
        return [
            L("Dear Sir or Madam,"),
            opening + "\n" + product,
            L("It has the following defect:") + "\n"
                + (trimmed.isEmpty ? L("(describe the defect here)") : trimmed),
            request,
            L("A copy of the receipt is attached. Please let me know how to bring or send you the product."),
            (L("Kind regards") + "\n" + sender).trimmingCharacters(in: .whitespacesAndNewlines)
        ].joined(separator: "\n\n")
    }
}
