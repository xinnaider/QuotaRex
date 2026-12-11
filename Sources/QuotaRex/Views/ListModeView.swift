import SwiftUI

struct ListModeView: View {
    let providers: [ProviderQuota]
    let selectedID: String?
    let onSelect: (String) -> Void
    let onInspect: (String) -> Void

    var body: some View {
        VStack(spacing: 2) {
            ForEach(providers) { provider in
                ListProviderRow(
                    provider: provider,
                    isSelected: provider.id == selectedID,
                    onTap: { onSelect(provider.id) },
                    onDoubleTap: { onInspect(provider.id) }
                )
            }
        }
        .padding(6)
    }
}

private struct ListProviderRow: View {
    let provider: ProviderQuota
    let isSelected: Bool
    let onTap: () -> Void
    let onDoubleTap: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(provider.isLow ? Theme.low : Color(hex: 0x14161A))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(provider.isLow ? Color.clear : Theme.line, lineWidth: 1)
                        )
                    ProviderIconView(
                        providerID: provider.id,
                        size: 13,
                        color: provider.isLow ? .white : Theme.fg2
                    )
                }
                .frame(width: 22, height: 22)

                VStack(spacing: 5) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(provider.displayName)
                            .font(Theme.mono(12.5, weight: .medium))
                            .foregroundStyle(Theme.fg)
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        Text("\(provider.headlineRemaining)%")
                            .font(Theme.mono(12.5, weight: .semibold))
                            .foregroundStyle(provider.isLow ? Theme.low : Theme.fg)
                    }

                    GeometryReader { geo in
                        let ratio = max(0, min(1, CGFloat(provider.headlineRemaining) / 100.0))
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Theme.track)
                            Capsule()
                                .fill(provider.isLow ? Theme.low : Theme.ok)
                                .frame(width: max(2, geo.size.width * ratio))
                                .animation(.easeOut(duration: 0.22), value: provider.headlineRemaining)
                        }
                    }
                    .frame(height: 2)
                }

                Text(resetText)
                    .font(Theme.mono(10.5, weight: .regular))
                    .foregroundStyle(Theme.fg3)
                    .frame(minWidth: 48, alignment: .trailing)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? Theme.elevated : (isHovered ? Color.white.opacity(0.02) : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? Theme.line : Color.clear, lineWidth: 1)
            )
            .animation(.easeOut(duration: 0.14), value: isSelected)
            .animation(.easeOut(duration: 0.12), value: isHovered)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(TapGesture(count: 2).onEnded { onDoubleTap() })
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(provider.displayName), \(provider.headlineRemaining) percent")
    }

    private var resetText: String {
        if provider.isHeadlineUnused { return "sem uso" }
        return provider.headlineReset ?? ""
    }
}
