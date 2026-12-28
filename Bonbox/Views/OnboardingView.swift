import SwiftUI
import SwiftData

/// The introduction at the first start: language first, then what the app does.
struct OnboardingView: View {
    var onFinish: () -> Void
    @Environment(\.modelContext) private var context
    @State private var page = DemoMode.introPage ?? 0
    private let pageCount = 5

    var body: some View {
        TabView(selection: $page) {
            languagePage.tag(0)
            IntroPage(title: "Every receipt at hand",
                      text: "Scan the receipt right after shopping. Thermal paper fades, the picture doesn't. Shop, date and products are read for you.") {
                SampleReceipt()
            }
            .tag(1)
            IntroPage(title: "Know how long you are covered",
                      text: "The legal warranty is your right against the seller. A guarantee often comes from the manufacturer on top. Bonbox works out when both end.") {
                SamplePeriods()
            }
            .tag(2)
            IntroPage(title: "Reminded in time, ready to complain",
                      text: "You get a reminder before a period ends. If something breaks, Bonbox shows who is responsible and writes the letter to go with your receipt.") {
                SampleReminder()
            }
            .tag(3)
            IntroPage(title: "Your data stays on your iPhone",
                      text: "No account, no ads, no tracking. Reading receipts works without internet, too.") {
                IntroSymbol(name: "lock.fill")
            }
            .tag(4)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .safeAreaInset(edge: .bottom) { controls }
        .background(AppBackground())
    }

    // MARK: Language

    private var languagePage: some View {
        IntroPage(title: "Welcome to Bonbox", text: "Which language would you like to use?", pictureHeight: 150) {
            IntroSymbol(name: "scroll.fill")
        } more: {
            VStack(spacing: 12) {
                ForEach(AppLanguage.allCases) { language in
                    let isSelected = language == AppLanguage.current
                    Button {
                        AppSettings.choose(language)
                        Library.refresh(context)
                    } label: {
                        HStack {
                            Text(verbatim: language.name).font(.headline)
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                        }
                        .padding(18)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .glassCard(cornerRadius: 20)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }

    // MARK: Controls

    private var controls: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                ForEach(0..<pageCount, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? Color.accentColor : Color.primary.opacity(0.18))
                        .frame(width: index == page ? 22 : 8, height: 8)
                }
            }
            .accessibilityHidden(true)
            Button {
                if page < pageCount - 1 {
                    withAnimation { page += 1 }
                } else {
                    onFinish()
                }
            } label: {
                Text(page < pageCount - 1 ? "Continue" : "Get started")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .prominentButton()
            .controlSize(.large)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }
}

// MARK: Pages

private struct IntroPage<Picture: View, More: View>: View {
    var title: LocalizedStringKey
    var text: LocalizedStringKey
    /// Lower on the first page, so all languages are visible without scrolling.
    var pictureHeight: CGFloat = 260
    @ViewBuilder var picture: Picture
    @ViewBuilder var more: More

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                picture
                    .frame(maxWidth: .infinity, minHeight: pictureHeight)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(text)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                more.padding(.top, 8)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
            .padding(.vertical, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

extension IntroPage where More == EmptyView {
    init(title: LocalizedStringKey, text: LocalizedStringKey, @ViewBuilder picture: () -> Picture) {
        self.init(title: title, text: text, picture: picture, more: { EmptyView() })
    }
}

private struct IntroSymbol: View {
    var name: String

    var body: some View {
        Image(systemName: name)
            .symbolRenderingMode(.hierarchical)
            .font(.system(size: 60))
            .foregroundStyle(.tint)
            .frame(width: 132, height: 132)
            .glassCard(cornerRadius: 66)
    }
}

/// A receipt inside the corners of the scanner.
private struct SampleReceipt: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Capsule().fill(Color.accentColor).frame(width: 96, height: 10)
            row("Coffee machine", 349)
            row("Headphones", 89.95)
            row("Washing machine", 649)
        }
        .font(.subheadline)
        .lineLimit(1)
        .padding(.horizontal, 18)
        .padding(.top, 20)
        .padding(.bottom, 32)
        .frame(width: 250)
        .receiptPaper()
        .padding(22)
        .overlay { ScannerCorners().stroke(Color.accentColor, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)) }
    }

    private func row(_ name: LocalizedStringKey, _ price: Double) -> some View {
        HStack {
            Text(name)
            Spacer()
            Text(Formatters.price(price, currency: "EUR")).monospacedDigit().foregroundStyle(.secondary)
        }
    }
}

private struct ScannerCorners: Shape {
    func path(in rect: CGRect) -> Path {
        let length: CGFloat = 30
        var path = Path()
        for (x, y) in [(rect.minX, rect.minY), (rect.maxX, rect.minY), (rect.maxX, rect.maxY), (rect.minX, rect.maxY)] {
            let inX: CGFloat = x == rect.minX ? length : -length
            let inY: CGFloat = y == rect.minY ? length : -length
            path.move(to: CGPoint(x: x + inX, y: y))
            path.addLine(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x, y: y + inY))
        }
        return path
    }
}

private struct SamplePeriods: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Washing machine").font(.title3.bold())
            period("Legal warranty", days: 300, value: 0.4)
            period("Guarantee", days: 1400, value: 0.77)
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 32)
        .frame(maxWidth: 320)
        .receiptPaper()
    }

    private func period(_ title: LocalizedStringKey, days: Int, value: Double) -> some View {
        let end = Calendar.current.date(byAdding: .day, value: days, to: .now) ?? .now
        return VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.headline)
            RemainingBar(value: value, status: .active)
            Text(Formatters.remaining(until: end)).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

private struct SampleReminder: View {
    var body: some View {
        VStack(spacing: 14) {
            card("bell.badge.fill", Theme.ending) {
                Text(verbatim: L("Coffee machine")).font(.headline)
                Text(verbatim: Formatters.remaining(until: Calendar.current.date(byAdding: .day, value: 30, to: .now) ?? .now))
            }
            card("envelope.fill", .accentColor) {
                Text("Complaint letter").font(.headline)
                Text("Send letter with receipt")
            }
        }
        .frame(maxWidth: 320)
    }

    private func card<Content: View>(_ symbol: String, _ color: Color, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(color, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            VStack(alignment: .leading, spacing: 3, content: content)
                .font(.subheadline)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(16)
        .glassCard()
    }
}
