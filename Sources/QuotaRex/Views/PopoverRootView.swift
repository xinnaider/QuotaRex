import SwiftUI

struct PopoverRootView: View {
    let store: QuotaStore

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                if store.isShowingConfig {
                    ConfigView(store: store)
                        .transition(.opacity)
                } else {
                    quotaContent
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.16), value: store.isShowingConfig)
            .animation(.easeInOut(duration: 0.16), value: store.viewMode)

            Rectangle()
                .fill(Theme.line)
                .frame(height: 1)

            bottomBar
        }
        .frame(width: 312)
        .background(Theme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
        .preferredColorScheme(.dark)
    }

    private var bottomBar: some View {
        HStack(spacing: 4) {
            Spacer()

            QuietIconButton(
                systemName: "arrow.clockwise",
                isActive: false,
                isDimmed: store.isLoading,
                accessibilityLabel: "Refresh"
            ) {
                store.refresh()
            }
            .keyboardShortcut("r", modifiers: .command)

            QuietIconButton(
                systemName: store.isShowingConfig ? "xmark" : "slider.horizontal.3",
                isActive: store.isShowingConfig,
                isDimmed: false,
                accessibilityLabel: store.isShowingConfig ? "Close config" : "Config"
            ) {
                withAnimation(.easeInOut(duration: 0.16)) {
                    store.isShowingConfig.toggle()
                }
            }
            .keyboardShortcut(",", modifiers: .command)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
    }

    @ViewBuilder
    private var quotaContent: some View {
        if store.providers.isEmpty {
            VStack(spacing: 6) {
                if store.isLoading {
                    Text("···")
                        .font(Theme.mono(12))
                        .foregroundStyle(Theme.fg3)
                } else if let error = store.errorMessage {
                    Text(error)
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.low)
                        .multilineTextAlignment(.center)
                } else {
                    Text("—")
                        .font(Theme.mono(12))
                        .foregroundStyle(Theme.fg3)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
            .padding(.horizontal, 12)
        } else {
            switch store.viewMode {
            case .list:
                ListModeView(
                    providers: store.providers,
                    selectedID: store.selectedProviderID,
                    onSelect: { store.selectedProviderID = $0 },
                    onInspect: { store.openInCapsules($0) }
                )
            case .capsules:
                CapsulesModeView(
                    providers: store.providers,
                    selected: store.selectedProvider,
                    onSelect: { store.selectedProviderID = $0 }
                )
            }
        }
    }
}

private struct QuietIconButton: View {
    let systemName: String
    let isActive: Bool
    let isDimmed: Bool
    let accessibilityLabel: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(isActive || isHovered ? Theme.fg : Theme.fg3)
                .opacity(isDimmed ? 0.35 : 1.0)
                .frame(width: 24, height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(isHovered ? Color.white.opacity(0.04) : Color.clear)
                )
                .animation(.easeInOut(duration: 0.16), value: isDimmed)
                .animation(.easeOut(duration: 0.12), value: isHovered)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(accessibilityLabel)
    }
}
