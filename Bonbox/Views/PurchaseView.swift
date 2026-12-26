import QuickLook
import SwiftUI
import SwiftData

/// One product: periods, receipt pictures and the way into a claim.
struct PurchaseView: View {
    let id: UUID
    @Query private var purchases: [Purchase]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var claiming = DemoMode.opensClaim
    @State private var confirmingDelete = false
    @State private var failed = false
    @State private var preview: URL?

    init(id: UUID) {
        self.id = id
        _purchases = Query(filter: #Predicate<Purchase> { $0.id == id })
    }

    var body: some View {
        Group {
            if let info = purchases.first?.info {
                content(info)
            } else {
                Color.clear
            }
        }
        .background(AppBackground())
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ info: PurchaseInfo) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 18) {
                    Text(info.name).font(.title.bold())
                    let covers = info.coverages()
                    if covers.isEmpty { Text("No cover").foregroundStyle(.secondary) }
                    ForEach(covers) { period($0) }
                    Divider()
                    facts(info)
                    if !info.note.isEmpty { Text(info.note).foregroundStyle(.secondary) }
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
                .padding(.bottom, 28)
                .frame(maxWidth: .infinity, alignment: .leading)
                .receiptPaper()

                Button { claiming = true } label: {
                    Label("Something broken?", systemImage: "wrench.and.screwdriver")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .prominentButton()
                .controlSize(.large)

                photos(info)
            }
            .padding(16)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { editing = true } label: { Label("Edit", systemImage: "pencil") }
                    Button(role: .destructive) { confirmingDelete = true } label: { Label("Delete", systemImage: "trash") }
                } label: {
                    Label("More", systemImage: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $editing) { PurchaseForm(editing: info) }
        .sheet(isPresented: $claiming) { ClaimView(info: info) }
        .quickLookPreview($preview, in: info.photos.map(PhotoStore.url))
        .confirmationDialog("Delete this product and its receipt?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                do {
                    try Library.delete(id, in: context)
                    dismiss()
                } catch {
                    failed = true
                }
            }
        }
        .alert("That didn't work. Please try again.", isPresented: $failed) { Button("OK") {} }
    }

    private func period(_ cover: Coverage) -> some View {
        let status = Warranty.status(daysLeft: cover.daysLeft())
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(cover.kind.title).font(.headline)
                Spacer()
                Text("until \(Formatters.date(cover.end))").font(.subheadline.monospacedDigit())
            }
            RemainingBar(value: cover.remaining(), status: status)
            HStack(alignment: .firstTextBaseline) {
                Text(Formatters.remaining(until: cover.end))
                    .foregroundStyle(status == .soon ? Theme.ending : .secondary)
                Spacer()
                Text(cover.provider).foregroundStyle(.secondary).lineLimit(1)
            }
            .font(.subheadline)
        }
    }

    private func facts(_ info: PurchaseInfo) -> some View {
        VStack(spacing: 9) {
            if !info.shop.isEmpty { LabeledContent("Shop", value: info.shop) }
            LabeledContent("Bought on", value: Formatters.date(info.date))
            if let price = info.price {
                LabeledContent("Price", value: Formatters.price(price, currency: info.currency))
            }
            if !info.serial.isEmpty {
                LabeledContent("Serial number") { Text(info.serial).textSelection(.enabled) }
            }
        }
    }

    @ViewBuilder
    private func photos(_ info: PurchaseInfo) -> some View {
        if info.photos.isEmpty {
            Button { editing = true } label: {
                Label("Add a picture of the receipt", systemImage: "doc.viewfinder")
            }
        } else {
            Text("Receipt").font(.title3.bold())
            ForEach(info.photos, id: \.self) { name in
                if let image = PhotoStore.thumbnail(name) {
                    Button { preview = PhotoStore.url(name) } label: {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Receipt picture, tap to enlarge"))
                }
            }
        }
    }
}
