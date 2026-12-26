import SwiftUI
import SwiftData

/// What to do when something breaks, with a letter that can be sent together with the receipt.
struct ClaimView: View {
    let info: PurchaseInfo
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppSettings.Key.senderName) private var sender = ""
    @State private var defect: String
    @State private var wish = ClaimWish.repair
    @State private var sharing = false
    @State private var copied = false

    init(info: PurchaseInfo) {
        self.info = info
        _defect = State(initialValue: info.defect)
    }

    private var claim: Claim { Claim(purchase: info) }
    private var letter: String { claim.letter(defect: defect, wish: wish, sender: sender) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(claim.advice) { advice in
                        Label {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(advice.title).font(.headline)
                                Text(advice.text).font(.subheadline).foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: advice.symbol).foregroundStyle(.tint)
                        }
                        .padding(.vertical, 3)
                    }
                } footer: {
                    Text("For purchases from shops in the EU. General information, not legal advice.")
                }

                Section("Your complaint") {
                    TextField("What is broken, and since when?", text: $defect, axis: .vertical)
                        .lineLimit(2...6)
                    Picker("I want", selection: $wish) {
                        ForEach(ClaimWish.allCases) { Text($0.title).tag($0) }
                    }
                    TextField("Your name", text: $sender)
                        .textContentType(.name)
                }

                Section {
                    Text(letter).font(.callout).textSelection(.enabled)
                    Button { sharing = true } label: {
                        Label("Send letter with receipt", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        UIPasteboard.general.string = letter
                        copied = true
                    } label: {
                        Label(copied ? "Copied" : "Copy letter", systemImage: copied ? "checkmark" : "doc.on.doc")
                    }
                } header: {
                    Text("Letter")
                }
            }
            .screenBackground()
            .navigationTitle("Something broken?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .onChange(of: letter) { copied = false }
            .sheet(isPresented: $sharing) {
                ShareSheet(text: letter, subject: claim.subject, files: info.photos.map(PhotoStore.url))
                    .presentationDetents([.medium, .large])
            }
        }
        .onDisappear(perform: remember)
    }

    /// Keeps the description of the defect for the next time.
    private func remember() {
        guard defect != info.defect,
              var current = Library.all(in: context).first(where: { $0.id == info.id }) else { return }
        current.defect = defect
        try? Library.save([current], in: context)
    }
}

/// System share sheet with the letter and the receipt pictures as attachments.
struct ShareSheet: UIViewControllerRepresentable {
    var text: String
    var subject: String
    var files: [URL]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let letter: [Any] = text.isEmpty ? [] : [Letter(text: text, subject: subject)]
        return UIActivityViewController(activityItems: letter + files.map { $0 as Any }, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}

    /// Text item that also gives Mail a subject.
    private final class Letter: NSObject, UIActivityItemSource {
        let text: String
        let subject: String

        init(text: String, subject: String) {
            self.text = text
            self.subject = subject
        }

        func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any { text }

        func activityViewController(_ controller: UIActivityViewController,
                                    itemForActivityType type: UIActivity.ActivityType?) -> Any? { text }

        func activityViewController(_ controller: UIActivityViewController,
                                    subjectForActivityType type: UIActivity.ActivityType?) -> String { subject }
    }
}
