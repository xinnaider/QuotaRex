import SwiftUI

struct CapsulesModeView: View {
    let providers: [ProviderQuota]
    let selected: ProviderQuota?
    let onSelect: (String) -> Void

    var body: some View {
        VStack(spacing: 0) {
            capsuleDock
                .padding(10)

            Rectangle()
                .fill(Theme.line)
                .frame(height: 1)

            if let provider = selected {
                FocusDetailView(provider: provider)
                    .padding(12)
                    .id(provider.id)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.14), value: selected?.id)
    }

    private var capsuleDock: some View {
        let count = max(1, min(4, providers.count))
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: count)
        return LazyVGrid(columns: columns, spacing: 6) {
            ForEach(providers) { provider in
                CapsuleTile(
                    provider: provider,
                    isActive: provider.id == selected?.id,
                    onTap: { onSelect(provider.id) }
                )
            }
        }
    }
}

private struct CapsuleTile: View {
    let provider: ProviderQuota
    let isActive: Bool
    let onTap: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: (provider.isLow && isActive)
                                ? [Theme.capsuleLowTop, Theme.capsuleLowBottom]
                                : [Theme.capsuleTop, Theme.capsuleBottom],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                DotMatrixTexture()
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .padding(2)
                    .opacity(provider.isLow && isActive ? 0.14 : 0.09)

                VStack(spacing: 5) {
                    ProviderIconView(
                        providerID: provider.id,
                        size: 17,
                        color: provider.isLow ? Theme.low : Theme.fg
                    )
                    Text("\(provider.headlineRemaining)%")
                        .font(Theme.mono(11, weight: .medium))
                        .foregroundStyle(provider.isLow ? Theme.low : Theme.fg)
                }
            }
            .frame(height: 58)
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
            .opacity(isActive ? 1.0 : (isHovered ? 0.80 : 0.60))
            .animation(.easeInOut(duration: 0.15), value: isActive)
            .animation(.easeOut(duration: 0.12), value: isHovered)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel("\(provider.displayName), \(provider.headlineRemaining) percent")
    }

    private var borderColor: Color {
        if isActive {
            return provider.isLow ? Theme.low.opacity(0.55) : Theme.lineHi
        }
        return Theme.line
    }
}

private struct DotMatrixTexture: View {
    var body: some View {
        Canvas { context, size in
            let step: CGFloat = 4
            var y: CGFloat = 2
            while y < size.height {
                var x: CGFloat = 2
                while x < size.width {
                    let rect = CGRect(x: x, y: y, width: 1.2, height: 1.2)
                    context.fill(Path(ellipseIn: rect), with: .color(.white))
                    x += step
                }
                y += step
            }
        }
        .allowsHitTesting(false)
    }
}

private struct FocusDetailView: View {
    let provider: ProviderQuota

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                HStack(spacing: 7) {
                    ProviderIconView(
                        providerID: provider.id,
                        size: 14,
                        color: provider.isLow ? Theme.low : Theme.fg
                    )
                    Text(provider.displayName)
                        .font(Theme.mono(13.5, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                }
                Spacer()
                if let plan = provider.plan {
                    Text(plan)
                        .font(Theme.mono(11, weight: .regular))
                        .foregroundStyle(Theme.fg3)
                }
            }

            ForEach(Array(provider.windows.enumerated()), id: \.element.id) { index, window in
                if index > 0, window.group != provider.windows[index - 1].group {
                    Rectangle()
                        .fill(Theme.line)
                        .frame(height: 1)
                        .padding(.vertical, 2)
                }
                WindowMeter(window: window)
            }
        }
    }
}

private struct WindowMeter: View {
    let window: QuotaWindow

    private let segmentCount = 16

    var body: some View {
        let lit = Int((Double(window.remaining) / 100.0 * Double(segmentCount)).rounded())
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(window.label)
                    .font(Theme.mono(11, weight: .regular))
                    .foregroundStyle(Theme.fg2)
                Spacer()
                if window.isUnused {
                    Text("sem uso")
                        .font(Theme.mono(11, weight: .regular))
                        .foregroundStyle(Theme.fg3)
                } else if let reset = window.reset {
                    Text("\(window.remaining)% · \(reset)")
                        .font(Theme.mono(11, weight: .medium))
                        .foregroundStyle(window.isLow ? Theme.low : Theme.fg)
                } else {
                    Text("\(window.remaining)%")
                        .font(Theme.mono(11, weight: .medium))
                        .foregroundStyle(window.isLow ? Theme.low : Theme.fg)
                }
            }

            HStack(spacing: 3) {
                ForEach(0..<segmentCount, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(index < lit ? (window.isLow ? Theme.low : Theme.ok) : Theme.track)
                        .frame(height: 7)
                }
            }
            .animation(.easeOut(duration: 0.2), value: window.remaining)
        }
    }
}
