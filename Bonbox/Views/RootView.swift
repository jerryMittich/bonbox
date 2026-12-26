import SwiftUI
import SwiftData

struct RootView: View {
    @AppStorage(AppSettings.Key.hasOnboarded) private var hasOnboarded = false
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab = DemoMode.initialTab
    private let router = Router.shared

    var body: some View {
        Group {
            if hasOnboarded && DemoMode.introPage == nil {
                tabs
            } else {
                OnboardingView { withAnimation { hasOnboarded = true } }
            }
        }
        .environment(\.locale, AppLanguage.current.locale)
        .onOpenURL { router.open($0) }
        .onChange(of: router.requested) { _, id in
            if id != nil { tab = 0 }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            DemoMode.markForeground(phase == .active)
            // Schedules reminders that did not fit before, and drops expired items from the widget.
            if phase == .active { Library.refresh(context) }
        }
    }

    private var tabs: some View {
        TabView(selection: $tab) {
            ReceiptsView()
                .tabItem { Label("Receipts", systemImage: "scroll.fill") }
                .tag(0)
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(1)
        }
    }
}
