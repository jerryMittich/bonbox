import SwiftUI

/// Shared look: cobalt blue like carbon copies (AccentColor asset), pink like the stripe that
/// announces the end of a receipt roll, and Liquid Glass on iOS 26 with a material fallback.
enum Theme {
    static let cobalt = Color(red: 0.137, green: 0.251, blue: 0.851)
    static let periwinkle = Color(red: 0.557, green: 0.635, blue: 1.0)
    /// Periods that end soon.
    static let ending = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(red: 1.0, green: 0.48, blue: 0.64, alpha: 1)
                                           : UIColor(red: 0.83, green: 0.06, blue: 0.31, alpha: 1)
    })

    static func color(_ status: CoverageStatus) -> Color {
        switch status {
        case .active: .accentColor
        case .soon: ending
        case .expired: .secondary
        }
    }
}

struct AppBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: scheme == .dark
                    ? [Color(red: 0.06, green: 0.09, blue: 0.30), Color(red: 0.02, green: 0.03, blue: 0.11)]
                    : [Color(red: 0.80, green: 0.84, blue: 1.0), Color(red: 0.96, green: 0.97, blue: 1.0)],
                startPoint: .top,
                endPoint: .bottom
            )
            Circle()
                .fill(Theme.periwinkle.opacity(scheme == .dark ? 0.28 : 0.55))
                .frame(width: 340, height: 340)
                .blur(radius: 90)
                .offset(x: 140, y: -300)
            Circle()
                .fill(Theme.cobalt.opacity(scheme == .dark ? 0.35 : 0.14))
                .frame(width: 300, height: 300)
                .blur(radius: 100)
                .offset(x: -160, y: 260)
        }
        .ignoresSafeArea()
    }
}

extension View {
    /// Rounded glass panel.
    @ViewBuilder
    func glassCard(cornerRadius: CGFloat = 24) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(.white.opacity(0.35), lineWidth: 0.5))
        }
    }

    /// Prominent glass button (primary actions). Always the dark blue: white on the light blue
    /// of dark mode would be hard to read.
    @ViewBuilder
    func prominentButton() -> some View {
        if #available(iOS 26.0, *) {
            self.buttonStyle(.glassProminent).tint(Theme.cobalt)
        } else {
            self.buttonStyle(.borderedProminent).tint(Theme.cobalt)
        }
    }

    /// Lets the gradient show through lists and forms.
    func screenBackground() -> some View {
        self.scrollContentBackground(.hidden)
            .background(AppBackground())
    }
}

/// Paper with a torn lower edge, the look of a receipt.
struct ReceiptShape: Shape {
    var tooth: CGFloat = 12

    func path(in rect: CGRect) -> Path {
        let count = max(1, (rect.width / tooth).rounded())
        let width = rect.width / count
        let base = rect.maxY - width / 2
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: base))
        for index in 0..<Int(count) {
            let right = rect.maxX - CGFloat(index) * width
            path.addLine(to: CGPoint(x: right - width / 2, y: rect.maxY))
            path.addLine(to: CGPoint(x: right - width, y: base))
        }
        path.closeSubpath()
        return path
    }
}

extension View {
    /// Receipt paper; the pink stripe marks what ends soon, as at the end of a receipt roll.
    func receiptPaper(ending: Bool = false) -> some View {
        self.background {
            ReceiptShape()
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                .overlay(alignment: .leading) {
                    if ending {
                        Rectangle().fill(Theme.ending.opacity(0.8)).frame(width: 8)
                    }
                }
                .clipShape(ReceiptShape())
                .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
        }
    }
}

/// Remaining share of a period.
struct RemainingBar: View {
    var value: Double
    var status: CoverageStatus

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.09))
                Capsule().fill(Theme.color(status)).frame(width: proxy.size.width * value)
            }
        }
        .frame(height: 7)
        .accessibilityHidden(true)
    }
}
