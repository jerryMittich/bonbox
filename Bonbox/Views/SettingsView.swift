import SwiftUI
import SwiftData
import UserNotifications

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var purchases: [Purchase]
    @AppStorage(AppSettings.Key.remindersOn) private var remindersOn = true
    @AppStorage(AppSettings.Key.reminderDays) private var reminderDays = 30
    @AppStorage(AppSettings.Key.senderName) private var sender = ""
    @State private var denied = false
    @State private var export: ExportFile?
    @State private var exportFailed = false

    private struct ExportFile: Identifiable {
        var url: URL
        var id: URL { url }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Remind me before the end", isOn: $remindersOn)
                    if remindersOn {
                        Picker("First reminder", selection: $reminderDays) {
                            ForEach(AppSettings.reminderChoices, id: \.self) { Text("\($0) days before").tag($0) }
                        }
                        if denied {
                            Button("Allow notifications in iOS Settings") {
                                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("Bonbox reminds you a second time 3 days before the end.")
                }

                Section {
                    Picker("Language", selection: Binding(get: { AppLanguage.current }, set: { language in
                        AppSettings.choose(language)
                        Library.refresh(context)
                    })) {
                        ForEach(AppLanguage.allCases) { Text(verbatim: $0.name).tag($0) }
                    }
                }

                Section("Complaint letter") {
                    TextField("Your name", text: $sender).textContentType(.name)
                }

                Section {
                    Button {
                        do { export = ExportFile(url: try CSVExporter.export(purchases.map(\.info))) } catch { exportFailed = true }
                    } label: {
                        Label("Export list (CSV)", systemImage: "square.and.arrow.up")
                    }
                    .disabled(purchases.isEmpty)
                } header: {
                    Text("Data")
                } footer: {
                    Text("All data and pictures are stored only on this device. They are part of your iPhone backup.")
                }

                Section {
                    LabeledContent("Version",
                                   value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")
                } footer: {
                    Text("Periods follow the rules for purchases from shops in the EU. General information, not legal advice.")
                }
            }
            .screenBackground()
            .navigationTitle("Settings")
            .sheet(item: $export) { file in
                ShareSheet(text: "", subject: "Bonbox", files: [file.url]).presentationDetents([.medium, .large])
            }
            .alert("That didn't work. Please try again.", isPresented: $exportFailed) { Button("OK") {} }
            .onChange(of: remindersOn) { _, on in
                if on { NotificationService.requestAuthorization() }
                Library.refresh(context)
            }
            .onChange(of: reminderDays) { Library.refresh(context) }
            .task(id: scenePhase) {
                let settings = await UNUserNotificationCenter.current().notificationSettings()
                denied = settings.authorizationStatus == .denied
            }
        }
    }
}
