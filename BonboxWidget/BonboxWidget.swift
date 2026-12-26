import SwiftUI
import WidgetKit

@main
struct BonboxWidgetBundle: WidgetBundle {
    var body: some Widget {
        DeadlinesWidget()
    }
}

struct DeadlinesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetSnapshot.widgetKind, provider: DeadlinesProvider()) { entry in
            DeadlinesView(entry: entry)
                .environment(\.locale, AppLanguage.current.locale)
                .containerBackground(for: .widget) { WidgetBackground() }
        }
        .configurationDisplayName("Bonbox")
        .description("What runs out of warranty next.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: Timeline

struct DeadlinesEntry: TimelineEntry {
    let date: Date
    let items: [WidgetSnapshot.Item]
}

struct DeadlinesProvider: TimelineProvider {
    private static func sample(_ now: Date) -> [WidgetSnapshot.Item] {
        func item(_ name: String, _ kind: CoverageKind, sinceMonths: Int, inDays: Int) -> WidgetSnapshot.Item {
            let calendar = Calendar.current
            return WidgetSnapshot.Item(id: UUID(), name: name, kind: kind,
                                       start: calendar.date(byAdding: .month, value: -sinceMonths, to: now) ?? now,
                                       end: calendar.date(byAdding: .day, value: inDays, to: now) ?? now)
        }
        return [item(L("Coffee machine"), .statutory, sinceMonths: 23, inDays: 36),
                item(L("Headphones"), .statutory, sinceMonths: 9, inDays: 440),
                item(L("Washing machine"), .guarantee, sinceMonths: 14, inDays: 1400)]
    }

    /// Loads the list and switches to the language of the app.
    private static func load() -> WidgetSnapshot {
        let snapshot = WidgetSnapshot.load() ?? WidgetSnapshot(items: [])
        if let language = snapshot.language { LanguageStore.shared.current = language }
        return snapshot
    }

    func placeholder(in context: Context) -> DeadlinesEntry {
        DeadlinesEntry(date: .now, items: Self.sample(.now))
    }

    func getSnapshot(in context: Context, completion: @escaping (DeadlinesEntry) -> Void) {
        let snapshot = Self.load()
        let items = context.isPreview ? Self.sample(.now) : snapshot.covered(on: .now)
        completion(DeadlinesEntry(date: .now, items: items))
    }

    /// The remaining days change at midnight.
    func getTimeline(in context: Context, completion: @escaping (Timeline<DeadlinesEntry>) -> Void) {
        let snapshot = Self.load()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let days = [Date.now] + (1...7).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        let entries = days.map { DeadlinesEntry(date: $0, items: snapshot.covered(on: $0)) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

// MARK: Views

private enum Palette {
    static func color(_ status: CoverageStatus, _ scheme: ColorScheme) -> Color {
        status == .soon
            ? (scheme == .dark ? Color(red: 1.0, green: 0.48, blue: 0.64) : Color(red: 0.83, green: 0.06, blue: 0.31))
            : (scheme == .dark ? Color(red: 0.557, green: 0.635, blue: 1.0) : Color(red: 0.137, green: 0.251, blue: 0.851))
    }
}

private struct WidgetBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(
            colors: scheme == .dark
                ? [Color(red: 0.09, green: 0.13, blue: 0.40), Color(red: 0.03, green: 0.04, blue: 0.14)]
                : [Color(red: 0.84, green: 0.87, blue: 1.0), .white],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct DeadlinesView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let entry: DeadlinesEntry

    var body: some View {
        switch family {
        case .systemMedium: medium
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
        default: small
        }
    }

    private func status(_ item: WidgetSnapshot.Item) -> CoverageStatus {
        Warranty.status(daysLeft: item.coverage.daysLeft(on: entry.date))
    }

    private func left(_ item: WidgetSnapshot.Item) -> String {
        Formatters.remaining(until: item.end, on: entry.date)
    }

    private var emptyText: some View {
        Label("Add a receipt in Bonbox", systemImage: "scroll")
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var small: some View {
        if let item = entry.items.first {
            VStack(alignment: .leading, spacing: 5) {
                Label("Next to end", systemImage: "scroll.fill")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text(item.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                Text(left(item))
                    .font(.title3.bold())
                    .foregroundStyle(Palette.color(status(item), scheme))
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                ProgressView(value: item.coverage.remaining(on: entry.date)).tint(Palette.color(status(item), scheme))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(item.url)
        } else {
            emptyText
        }
    }

    @ViewBuilder
    private var medium: some View {
        if entry.items.isEmpty {
            emptyText
        } else {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(entry.items.prefix(3)) { item in
                    Link(destination: item.url) {
                        VStack(spacing: 4) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(item.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                                Spacer()
                                Text(left(item))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Palette.color(status(item), scheme))
                                    .lineLimit(1)
                            }
                            ProgressView(value: item.coverage.remaining(on: entry.date))
                                .tint(Palette.color(status(item), scheme))
                        }
                    }
                }
            }
        }
    }

    // MARK: Lock Screen

    @ViewBuilder
    private var circular: some View {
        if let item = entry.items.first {
            Gauge(value: item.coverage.remaining(on: entry.date)) {
                Image(systemName: "scroll")
            } currentValueLabel: {
                Text("\(item.coverage.daysLeft(on: entry.date))")
            }
            .gaugeStyle(.accessoryCircular)
            .widgetURL(item.url)
        } else {
            Image(systemName: "scroll").font(.title2)
        }
    }

    @ViewBuilder
    private var rectangular: some View {
        if let item = entry.items.first {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name).font(.headline).lineLimit(1).widgetAccentable()
                Text(left(item)).lineLimit(1)
                ProgressView(value: item.coverage.remaining(on: entry.date))
            }
            .widgetURL(item.url)
        } else {
            emptyText
        }
    }

    @ViewBuilder
    private var inline: some View {
        if let item = entry.items.first {
            Label("\(item.name): \(left(item))", systemImage: "scroll")
                .widgetURL(item.url)
        } else {
            Text("Bonbox")
        }
    }
}
