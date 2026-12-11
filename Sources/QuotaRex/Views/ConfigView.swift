import AppKit
import ServiceManagement
import SwiftUI

struct ConfigView: View {
    let store: QuotaStore

    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            sectionGroup {
                VStack(alignment: .leading, spacing: 8) {
                    rowTitle("Layout")
                    segmented(
                        items: ViewMode.allCases,
                        selected: store.viewMode,
                        label: { $0 == .list ? "01 List" : "02 Capsules" },
                        onSelect: { store.viewMode = $0 }
                    )
                }
                .padding(10)

                hairline

                VStack(alignment: .leading, spacing: 8) {
                    rowTitle("Menu bar")
                    segmented(
                        items: MenuBarStyle.allCases,
                        selected: store.menuBarStyle,
                        label: { $0.rawValue },
                        onSelect: { store.menuBarStyle = $0 }
                    )
                }
                .padding(10)
            }

            sectionGroup {
                HStack {
                    rowTitle("Refresh")
                    Spacer()
                    HStack(spacing: 2) {
                        ForEach([1, 3, 5], id: \.self) { mins in
                            let isSelected = store.refreshIntervalMinutes == mins
                            Button {
                                store.refreshIntervalMinutes = mins
                            } label: {
                                Text("\(mins)m")
                                    .font(Theme.mono(10.5, weight: isSelected ? .medium : .regular))
                                    .foregroundStyle(isSelected ? Theme.fg : Theme.fg3)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(
                                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                                            .fill(isSelected ? Theme.elevated : Color.clear)
                                    )
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(2)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Theme.bg)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(Theme.line, lineWidth: 1)
                    )
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)

                hairline

                HStack {
                    rowTitle("Launch at login")
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { launchAtLogin },
                        set: { toggleLaunchAtLogin($0) }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .tint(Theme.fg2)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }

            sectionGroup {
                Button {
                    NSApplication.shared.terminate(nil)
                } label: {
                    HStack {
                        Text("Quit QuotaRex")
                            .font(Theme.mono(11.5, weight: .regular))
                            .foregroundStyle(Theme.fg2)
                        Spacer()
                        Text("⌘Q")
                            .font(Theme.mono(10.5, weight: .regular))
                            .foregroundStyle(Theme.fg3)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut("q", modifiers: .command)
            }
        }
        .padding(12)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 6) {
            Button {
                withAnimation(.easeInOut(duration: 0.14)) {
                    store.isShowingConfig = false
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 10, weight: .semibold))
                    Text("Settings")
                        .font(Theme.mono(12, weight: .semibold))
                }
                .foregroundStyle(Theme.fg)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Spacer()

            Text("v0.1")
                .font(Theme.mono(10.5, weight: .regular))
                .foregroundStyle(Theme.fg3)
        }
        .padding(.horizontal, 2)
    }

    private var hairline: some View {
        Rectangle()
            .fill(Theme.line)
            .frame(height: 1)
    }

    private func rowTitle(_ text: String) -> some View {
        Text(text)
            .font(Theme.mono(11, weight: .regular))
            .foregroundStyle(Theme.fg2)
    }

    private func sectionGroup<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.025))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private func segmented<T: Hashable>(
        items: [T],
        selected: T,
        label: @escaping (T) -> String,
        onSelect: @escaping (T) -> Void
    ) -> some View {
        HStack(spacing: 2) {
            ForEach(items, id: \.self) { item in
                let isSelected = item == selected
                Button {
                    withAnimation(.easeInOut(duration: 0.14)) {
                        onSelect(item)
                    }
                } label: {
                    Text(label(item))
                        .font(Theme.mono(10.5, weight: isSelected ? .medium : .regular))
                        .foregroundStyle(isSelected ? Theme.fg : Theme.fg3)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(isSelected ? Theme.elevated : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(isSelected ? Theme.line : Color.clear, lineWidth: 1)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Theme.bg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private func toggleLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = SMAppService.mainApp.status == .enabled
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
