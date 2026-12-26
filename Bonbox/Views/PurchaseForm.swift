import PhotosUI
import SwiftUI
import SwiftData
import UniformTypeIdentifiers

/// Adds a receipt (one entry per product) or edits one product.
struct PurchaseForm: View {
    let editing: PurchaseInfo?

    private struct Page: Identifiable {
        enum Source {
            case stored(String)
            case new(UIImage)
        }
        let id = UUID()
        var source: Source

        var image: UIImage? {
            switch source {
            case .stored(let name): PhotoStore.thumbnail(name)
            case .new(let image): image
            }
        }
    }

    private struct Product: Identifiable {
        let id = UUID()
        var name = ""
        var price = ""
        var isEmpty: Bool { name.trimmingCharacters(in: .whitespaces).isEmpty && price.isEmpty }
    }

    private enum Reading {
        case idle, running, found, nothing
    }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var draft: PurchaseInfo
    @State private var products: [Product]
    @State private var pages: [Page]
    @State private var suggestions: [ReceiptParser.Item] = []
    @State private var reading = Reading.idle
    /// The date starts as today; a date read from the receipt replaces it until the user picks one.
    @State private var dateIsChosen: Bool
    @State private var scanning = false
    @State private var pickingFile = false
    @State private var picked: [PhotosPickerItem] = []
    @State private var choosingPhotos = false
    @State private var problem: String?

    init(editing: PurchaseInfo?) {
        self.editing = editing
        var start = editing ?? PurchaseInfo()
        if editing == nil { start.currency = Locale.current.currency?.identifier ?? "EUR" }
        _draft = State(initialValue: start)
        _products = State(initialValue: [Product(name: start.name, price: Formatters.editable(start.price))])
        _pages = State(initialValue: start.photos.map { Page(source: .stored($0)) })
        _dateIsChosen = State(initialValue: editing != nil)
    }

    var body: some View {
        NavigationStack {
            Form {
                receiptSection
                productSection
                purchaseSection
                coverSection
                Section("More") {
                    TextField("Serial or order number", text: $draft.serial)
                        .autocorrectionDisabled()
                    TextField("Note, e.g. box is in the basement", text: $draft.note, axis: .vertical)
                }
            }
            .screenBackground()
            .navigationTitle(editing == nil ? "New receipt" : "Edit")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .interactiveDismissDisabled(hasInput)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
            .fullScreenCover(isPresented: $scanning) {
                DocumentScanner { images in
                    scanning = false
                    add(images)
                }
                .ignoresSafeArea()
            }
            .photosPicker(isPresented: $choosingPhotos, selection: $picked, maxSelectionCount: 10, matching: .images)
            .onChange(of: picked) { _, items in
                guard !items.isEmpty else { return }
                picked = []
                Task { await load(items) }
            }
            .fileImporter(isPresented: $pickingFile, allowedContentTypes: [.pdf, .image],
                          allowsMultipleSelection: true) { result in
                if case .success(let urls) = result { add(urls.flatMap(images(at:))) }
            }
            .alert(problem ?? "", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
                Button("OK") {}
            }
            .task {
                if DemoMode.opensForm { add([DemoMode.receiptImage()]) }
            }
        }
    }

    // MARK: Sections

    private var receiptSection: some View {
        Section {
            if DocumentScanner.isSupported || DemoMode.isActive {
                Button { scanning = DocumentScanner.isSupported } label: { Label("Scan receipt", systemImage: "doc.viewfinder").font(.headline) }
            }
            Button { choosingPhotos = true } label: { Label("Choose photo", systemImage: "photo.on.rectangle") }
            Button { pickingFile = true } label: { Label("Choose PDF or file", systemImage: "folder") }
            if !pages.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(pages) { page in thumbnail(page) }
                    }
                    .padding(.vertical, 4)
                }
            }
            switch reading {
            case .idle: EmptyView()
            case .running:
                HStack(spacing: 10) { ProgressView(); Text("Reading the receipt …") }
            case .found:
                Label("Read from the receipt. Please check the details.", systemImage: "checkmark.circle")
                    .foregroundStyle(.secondary)
            case .nothing:
                Label("Nothing clear to read. Please fill in the details.", systemImage: "text.magnifyingglass")
                    .foregroundStyle(.secondary)
            }
        } footer: {
            Text("Add the guarantee certificate too, if there is one.")
        }
    }

    private func thumbnail(_ page: Page) -> some View {
        Group {
            if let image = page.image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: "photo").foregroundStyle(.secondary)
            }
        }
        .frame(width: 88, height: 120)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(alignment: .topTrailing) {
            Button { pages.removeAll { $0.id == page.id } } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.6))
                    .padding(4)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Remove picture"))
        }
    }

    private var productSection: some View {
        Section {
            ForEach($products) { $product in
                HStack {
                    TextField("Product", text: $product.name)
                    TextField("Price", text: $product.price)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .frame(width: 96)
                }
            }
            .onDelete { offsets in
                products.remove(atOffsets: offsets)
                if products.isEmpty { products = [Product()] }
            }
            if editing == nil {
                Button { products.append(Product()) } label: { Label("Another product", systemImage: "plus") }
            }
            ForEach(suggestions, id: \.self) { item in
                Button { take(item) } label: {
                    HStack {
                        Label(item.name, systemImage: "plus.circle")
                        Spacer()
                        Text(Formatters.price(item.price, currency: draft.currency)).foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text(editing == nil ? "Products" : "Product")
        } footer: {
            if !suggestions.isEmpty {
                Text("Tap what else on this receipt you want to keep.")
            } else if editing == nil {
                Text("Each product gets its own entry with the same receipt.")
            }
        }
    }

    private var purchaseSection: some View {
        Section("Purchase") {
            TextField("Shop", text: $draft.shop)
            DatePicker("Bought or delivered on",
                       selection: Binding(get: { draft.date }, set: { draft.date = $0; dateIsChosen = true }),
                       in: ...Date.now, displayedComponents: .date)
        }
    }

    private var coverSection: some View {
        Section {
            Picker("Legal warranty", selection: $draft.statutoryMonths) {
                Text("2 years (new)").tag(24)
                Text("1 year (used)").tag(12)
                Text("None (private sale)").tag(0)
            }
            Picker("Guarantee", selection: $draft.guaranteeMonths) {
                Text("None").tag(0)
                Text("6 months").tag(6)
                Text("1 year").tag(12)
                ForEach([2, 3, 4, 5, 7, 10, 15, 20, 25, 30], id: \.self) { Text("\($0) years").tag($0 * 12) }
            }
            if draft.guaranteeMonths > 0 {
                TextField("Guarantor, e.g. the manufacturer", text: $draft.guarantor)
            }
            if editing != nil, draft.statutoryMonths > 0, Warranty.repairExtends(purchase: draft.date) {
                Toggle("Repaired under warranty", isOn: $draft.repaired)
            }
        } header: {
            Text("Cover")
        } footer: {
            Text("The legal warranty is your right against the seller. A guarantee is voluntary and usually comes from the manufacturer.")
        }
    }

    // MARK: Pictures

    private func images(at url: URL) -> [UIImage] {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        if UTType(filenameExtension: url.pathExtension)?.conforms(to: .pdf) == true {
            return PhotoStore.pages(ofPDF: url)
        }
        return (try? Data(contentsOf: url)).flatMap(UIImage.init(data:)).map { [$0] } ?? []
    }

    private func load(_ items: [PhotosPickerItem]) async {
        var images: [UIImage] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                images.append(image)
            }
        }
        add(images)
    }

    private func add(_ images: [UIImage]) {
        guard !images.isEmpty else { return }
        let ready = images.map(PhotoStore.prepared)
        pages += ready.map { Page(source: .new($0)) }
        reading = .running
        Task {
            let rows = await TextRecognizer.rows(in: ready)
            fill(from: ReceiptParser.parse(rows))
        }
    }

    /// Only fills what is still empty, so nothing the user typed gets lost.
    private func fill(from result: ReceiptParser.Result) {
        if draft.shop.isEmpty, let shop = result.shop { draft.shop = shop }
        if !dateIsChosen, let date = result.date {
            draft.date = date
            dateIsChosen = true
        }
        if editing == nil {
            var items = result.items
            // The most expensive item is most likely the one with a warranty; the others are offered.
            if products.allSatisfy(\.isEmpty), let main = items.max(by: { $0.price < $1.price }) {
                items.removeAll { $0 == main }
                products = [Product(name: main.name, price: Formatters.editable(main.price))]
            }
            var seen = Set(suggestions)
            suggestions += items.filter { seen.insert($0).inserted }
        }
        reading = result.isEmpty ? .nothing : .found
    }

    private func take(_ item: ReceiptParser.Item) {
        suggestions.removeAll { $0 == item }
        products.removeAll(where: \.isEmpty)
        products.append(Product(name: item.name, price: Formatters.editable(item.price)))
    }

    // MARK: Save

    private var hasInput: Bool {
        !pages.isEmpty || !products.allSatisfy(\.isEmpty) || editing != nil
    }

    private func save() {
        let filled = products.filter { !$0.isEmpty }
        guard !filled.isEmpty, filled.allSatisfy({ !$0.name.trimmingCharacters(in: .whitespaces).isEmpty }) else {
            problem = String(localized: "Give every product a name.")
            return
        }
        guard filled.allSatisfy({ $0.price.isEmpty || Formatters.amount(from: $0.price) != nil }) else {
            problem = String(localized: "One of the prices is not a number.")
            return
        }
        var written: [String] = []
        do {
            draft.photos = try pages.map { page in
                switch page.source {
                case .stored(let name): return name
                case .new(let image):
                    let name = try PhotoStore.save(image)
                    written.append(name)
                    return name
                }
            }
            let infos = filled.map { product -> PurchaseInfo in
                var info = draft
                if editing == nil { info.id = UUID() }
                info.name = product.name.trimmingCharacters(in: .whitespaces)
                info.price = Formatters.amount(from: product.price)
                info.shop = draft.shop.trimmingCharacters(in: .whitespaces)
                if info.guaranteeMonths == 0 { info.guarantor = "" }
                return info
            }
            try Library.save(infos, in: context)
            // Asking now makes sense to the user: there is something to be reminded of.
            if AppSettings.remindersOn { NotificationService.requestAuthorization() }
            dismiss()
        } catch {
            context.rollback()
            PhotoStore.deleteUnused(written, in: context)
            problem = String(localized: "Saving didn't work. Is there enough free storage?")
        }
    }
}
