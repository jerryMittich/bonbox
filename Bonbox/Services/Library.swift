import Foundation
import SwiftData
import WidgetKit

/// All changes to the stored purchases go through here, so that widgets and reminders follow.
@MainActor
enum Library {
    static func all(in context: ModelContext) -> [PurchaseInfo] {
        ((try? context.fetch(FetchDescriptor<Purchase>())) ?? []).map(\.info)
    }

    static func save(_ infos: [PurchaseInfo], in context: ModelContext) throws {
        var replaced: [String] = []
        for info in infos {
            if let existing = find(info.id, in: context) {
                replaced += existing.photos.filter { !info.photos.contains($0) }
                existing.apply(info)
            } else {
                context.insert(Purchase(info))
            }
        }
        try context.save()
        PhotoStore.deleteUnused(replaced, in: context)
        refresh(context)
    }

    static func delete(_ id: UUID, in context: ModelContext) throws {
        guard let purchase = find(id, in: context) else { return }
        let photos = purchase.photos
        context.delete(purchase)
        try context.save()
        PhotoStore.deleteUnused(photos, in: context)
        refresh(context)
    }

    /// Brings reminders and widgets up to date.
    static func refresh(_ context: ModelContext, now: Date = .now) {
        guard let purchases = try? context.fetch(FetchDescriptor<Purchase>()) else { return }
        let infos = purchases.map(\.info)
        NotificationService.schedule(infos)

        let snapshot = widgetSnapshot(infos, now: now)
        guard snapshot != WidgetSnapshot.load() else { return }
        snapshot.save()
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetSnapshot.widgetKind)
    }

    static func widgetSnapshot(_ infos: [PurchaseInfo], now: Date = .now) -> WidgetSnapshot {
        let items = infos.sortedByUrgency(on: now).compactMap { info -> WidgetSnapshot.Item? in
            guard let cover = info.longest(), cover.daysLeft(on: now) >= 0 else { return nil }
            return WidgetSnapshot.Item(id: info.id, name: info.name, kind: cover.kind, start: cover.start, end: cover.end)
        }
        // Enough for the medium widget even after some have run out.
        return WidgetSnapshot(items: Array(items.prefix(20)), language: .current)
    }

    private static func find(_ id: UUID, in context: ModelContext) -> Purchase? {
        var descriptor = FetchDescriptor<Purchase>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }
}
