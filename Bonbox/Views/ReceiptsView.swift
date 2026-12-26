import SwiftUI
import SwiftData

struct ReceiptsView: View {
    enum Filter: String, CaseIterable, Identifiable {
        case all, soon, expired
        var id: String { rawValue }
        var title: LocalizedStringKey {
            switch self {
            case .all: "All"
            case .soon: "Ending soon"
            case .expired: "Expired"
            }
        }
    }

    @Query private var purchases: [Purchase]
    @State private var path = DemoMode.initialPath
    @State private var filter = Filter.all
    @State private var query = ""
    @State private var adding = DemoMode.opensForm
    private let router = Router.shared

    var body: some View {
        let infos = purchases.map(\.info)
        NavigationStack(path: $path) {
            Group {
                if infos.isEmpty {
                    empty
                } else {
                    list(infos)
                }
            }
            .background(AppBackground())
            .navigationTitle("Bonbox")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { adding = true } label: { Label("Add receipt", systemImage: "plus") }
                }
            }
            .navigationDestination(for: UUID.self) { PurchaseView(id: $0) }
        }
        .sheet(isPresented: $adding) { PurchaseForm(editing: nil) }
        .onChange(of: router.requested, initial: true) { _, id in
            guard let id else { return }
            adding = false
            if purchases.contains(where: { $0.id == id }) { path = [id] }
            router.requested = nil
        }
    }

    private var empty: some View {
        ContentUnavailableView {
            Label("Your first receipt", systemImage: "scroll")
        } description: {
            Text("Scan it right after shopping. Bonbox works out the periods and reminds you in time.")
        } actions: {
            Button { adding = true } label: {
                Label("Add receipt", systemImage: "doc.viewfinder").padding(.horizontal, 8)
            }
            .prominentButton()
            .controlSize(.large)
        }
    }

    private func list(_ infos: [PurchaseInfo]) -> some View {
        let shown = infos.sortedByUrgency().filter { info in
            (query.isEmpty || info.matches(query)) && (filter == .all || info.status() == (filter == .soon ? .soon : .expired))
        }
        return ScrollView {
            LazyVStack(spacing: 16) {
                Text(summary(infos))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Picker("Filter", selection: $filter) {
                    ForEach(Filter.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                ForEach(shown) { info in
                    NavigationLink(value: info.id) { PurchaseCard(info: info) }
                        .buttonStyle(.plain)
                }
                if shown.isEmpty {
                    Text("Nothing here. Change the search or the filter.")
                        .foregroundStyle(.secondary)
                        .padding(.top, 32)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .searchable(text: $query, prompt: Text("Product, shop, serial number"))
    }

    private func summary(_ infos: [PurchaseInfo]) -> String {
        let states = infos.map { $0.status() }
        let covered = states.filter { $0 != .expired }.count
        let soon = states.filter { $0 == .soon }.count
        let first = String(localized: "\(covered) of \(infos.count) still covered")
        return soon == 0 ? first : first + " · " + String(localized: "\(soon) ending soon")
    }
}

struct PurchaseCard: View {
    var info: PurchaseInfo

    var body: some View {
        let status = info.status()
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text(info.name)
                    .font(.headline)
                    .foregroundStyle(status == .expired ? .secondary : .primary)
                Spacer()
                if let price = info.price {
                    Text(Formatters.price(price, currency: info.currency))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            if !info.shop.isEmpty {
                Text(info.shop).font(.subheadline).foregroundStyle(.secondary)
            }
            if let cover = info.longest() {
                Text(Formatters.remaining(until: cover.end))
                    .font(.title2.bold())
                    .foregroundStyle(status == .active ? Color.primary : Theme.color(status))
                    .padding(.top, 2)
                RemainingBar(value: cover.remaining(), status: status)
                HStack {
                    Text(cover.kind.title)
                    Spacer()
                    Text("until \(Formatters.date(cover.end))").monospacedDigit()
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            } else {
                Text("No cover").font(.title3.bold()).foregroundStyle(.secondary)
            }
        }
        .padding(.leading, status == .soon ? 24 : 18)
        .padding(.trailing, 18)
        .padding(.top, 16)
        .padding(.bottom, 24)
        .receiptPaper(ending: status == .soon)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
