import SwiftUI

/// The one-off ask for a GitHub star, over the popover. A click outside or Esc
/// is a "Not now".
struct StarPromptModal: View {
    @ObservedObject private var prompt = StarPrompt.shared

    var body: some View {
        ZStack {
            if prompt.isVisible {
                Color.black.opacity(0.28)
                    .contentShape(Rectangle())
                    .onTapGesture { prompt.dismiss() }
                card
                    .padding(.horizontal, 36)
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.16), value: prompt.isVisible)
    }

    private var card: some View {
        VStack(spacing: 16) {
            BrandMark(size: 52)
            Text("StockDock is built by one person.\nIs it useful to you?")
                .font(.inter(15, weight: .semibold, relativeTo: .headline))
                .foregroundStyle(DS.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 4) {
                Button { prompt.openRepo() } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "star.fill").font(.system(size: 12))
                        Text("Star on GitHub").font(.inter(13, weight: .semibold, relativeTo: .body))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(DS.brand))
                    .contentShape(Capsule())
                }
                Button { prompt.dismiss() } label: {
                    Text("Not now")
                        .font(.inter(12.5, weight: .medium, relativeTo: .body))
                        .foregroundStyle(DS.inkSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                }
                .keyboardShortcut(.cancelAction)
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(DS.card))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(DS.hairline))
        .shadow(color: .black.opacity(0.22), radius: 28, y: 12)
        .accessibilityAddTraits(.isModal)
    }
}
