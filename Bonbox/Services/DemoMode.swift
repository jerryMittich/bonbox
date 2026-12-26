import SwiftData
import UIKit

/// Sample data for App Store screenshots. Started with the launch argument `-demoMode`
/// (Debug builds only); see `.github/workflows/screenshots.yml`.
///
/// - `-demoTab N` opens tab N (0 Receipts, 1 Settings).
/// - `-demoDetail` opens the first product, `-demoClaim` its claim sheet as well.
/// - `-demoIntro N` opens page N of the introduction, `-demoLanguage it` switches the language
///   like a tap on it would.
/// - `-demoForm` opens the form for a new receipt and reads a sample receipt.
///
/// Demo data lives in memory only, so the real store is never touched.
enum DemoMode {
    static let isActive: Bool = {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-demoMode")
        #else
        return false
        #endif
    }()

    private static func has(_ argument: String) -> Bool {
        isActive && ProcessInfo.processInfo.arguments.contains(argument)
    }

    static var initialTab: Int { isActive ? UserDefaults.standard.integer(forKey: "demoTab") : 0 }
    static let introPage: Int? = has("-demoIntro") ? UserDefaults.standard.integer(forKey: "demoIntro") : nil
    static var opensForm: Bool { has("-demoForm") }
    static var opensClaim: Bool { has("-demoClaim") }
    static var initialPath: [UUID] { has("-demoDetail") || opensClaim ? [mainID] : [] }

    private static let mainID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!

    /// While the app is in front in demo mode, this file exists in its Documents folder.
    /// The screenshot workflow checks it, so it never captures the Home Screen.
    static func markForeground(_ active: Bool) {
        guard isActive,
              let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
                .appendingPathComponent("demo-foreground") else { return }
        if active {
            try? Data().write(to: url)
        } else {
            try? FileManager.default.removeItem(at: url)
        }
    }

    static func seed(_ container: ModelContainer, now: Date = .now) {
        if let language = UserDefaults.standard.string(forKey: "demoLanguage").flatMap(AppLanguage.init(rawValue:)) {
            LanguageStore.shared.current = language
        }
        let context = ModelContext(container)
        let text = Texts.current
        func day(_ months: Int, _ days: Int) -> Date {
            Calendar.current.date(byAdding: DateComponents(month: -months, day: -days), to: now) ?? now
        }
        let photo = (try? PhotoStore.save(receiptImage(now: day(4, 12)))).map { [$0] } ?? []
        let items = [
            PurchaseInfo(id: mainID, name: text.drill, shop: "Elektro Muster", date: day(4, 12), price: 129.99,
                         guaranteeMonths: 36, guarantor: text.maker, serial: "AB-4711-0815", photos: photo),
            PurchaseInfo(name: text.coffee, shop: "Haushalt Beispiel", date: day(22, 25), price: 349),
            PurchaseInfo(name: text.washer, shop: "Elektro Muster", date: day(14, 3), price: 649,
                         guaranteeMonths: 60, guarantor: text.maker),
            PurchaseInfo(name: text.headphones, shop: "Musterladen", date: day(9, 8), price: 89.95),
            PurchaseInfo(name: text.kettle, shop: "Haushalt Beispiel", date: day(31, 2), price: 39.5)
        ]
        for item in items { context.insert(Purchase(item)) }
        try? context.save()
    }

    /// A drawn receipt that text recognition can read.
    static func receiptImage(now: Date = .now) -> UIImage {
        let text = Texts.current
        let format = DateFormatter()
        format.dateFormat = "dd.MM.yyyy"
        let lines: [(String, String)] = [
            ("Elektro Muster", ""), ("Beispielweg 1", ""), ("", ""),
            (text.dateLabel, format.string(from: now)), ("", ""),
            (text.drill, "129,99"), (text.kettle, "39,50"), (text.battery, "4,99"), ("", ""),
            (text.total, "174,48")
        ]
        let size = CGSize(width: 900, height: 1080)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            UIColor(white: 0.97, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let style: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 40, weight: .medium), .foregroundColor: UIColor(white: 0.12, alpha: 1)
            ]
            for (index, line) in lines.enumerated() {
                let y = 90 + CGFloat(index) * 90
                (line.0 as NSString).draw(at: CGPoint(x: 70, y: y), withAttributes: style)
                let width = (line.1 as NSString).size(withAttributes: style).width
                (line.1 as NSString).draw(at: CGPoint(x: size.width - 70 - width, y: y), withAttributes: style)
            }
        }
    }

    private struct Texts {
        var drill, coffee, washer, headphones, kettle, battery, maker, dateLabel, total: String

        static var current: Texts {
            switch AppLanguage.current {
            case .de: Texts(drill: "Akkuschrauber", coffee: "Kaffeemaschine", washer: "Waschmaschine",
                             headphones: "Kopfhörer", kettle: "Wasserkocher", battery: "Batterien",
                             maker: "Muster Tools", dateLabel: "Datum", total: "SUMME")
            case .it: Texts(drill: "Avvitatore", coffee: "Macchina caffè", washer: "Lavatrice",
                             headphones: "Cuffie", kettle: "Bollitore", battery: "Batterie",
                             maker: "Muster Tools", dateLabel: "Data", total: "TOTALE")
            case .en: Texts(drill: "Cordless drill", coffee: "Coffee machine", washer: "Washing machine",
                           headphones: "Headphones", kettle: "Kettle", battery: "Batteries",
                           maker: "Muster Tools", dateLabel: "Date", total: "TOTAL")
            }
        }
    }
}
