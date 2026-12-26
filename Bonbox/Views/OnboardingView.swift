import SwiftUI

struct OnboardingView: View {
    var onFinish: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Image(systemName: "scroll.fill")
                    .symbolRenderingMode(.hierarchical)
                    .font(.system(size: 60))
                    .foregroundStyle(.tint)
                    .frame(width: 124, height: 124)
                    .glassCard(cornerRadius: 62)
                    .padding(.top, 40)
                Text("Every receipt at hand")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: 18) {
                    feature("doc.viewfinder", "Scan the receipt right after shopping. Thermal paper fades, the picture doesn't.")
                    feature("calendar.badge.clock", "Bonbox works out when the warranty and guarantee end.")
                    feature("bell.badge", "You get a reminder before a period ends.")
                    feature("wrench.and.screwdriver", "If something breaks, receipt, contact and letter are ready.")
                    feature("lock.fill", "Your data stays on your iPhone.")
                }
                .padding(20)
                .glassCard(cornerRadius: 28)
            }
            .padding(24)
        }
        .safeAreaInset(edge: .bottom) {
            Button(action: onFinish) {
                Text("Get started")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .prominentButton()
            .controlSize(.large)
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
        .background(AppBackground())
    }

    private func feature(_ icon: String, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 32)
            Text(text)
        }
    }
}
