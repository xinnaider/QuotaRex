import AppKit
import Observation
import SwiftUI

@main
struct QuotaRexApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        controller = StatusBarController(store: QuotaStore())
    }
}

@MainActor
final class StatusBarController: NSObject {
    private let store: QuotaStore
    private let statusItem: NSStatusItem
    private let panel: FloatingPanel
    private let hostingController: NSHostingController<PopoverRootView>
    private var globalClickMonitor: Any?
    private var localKeyMonitor: Any?
    private var panelTopY: CGFloat?

    private let panelWidth: CGFloat = 312

    init(store: QuotaStore) {
        self.store = store
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        let rootView = PopoverRootView(store: store)
        self.hostingController = NSHostingController(rootView: rootView)
        self.hostingController.view.wantsLayer = true
        self.hostingController.view.layer?.backgroundColor = NSColor.clear.cgColor

        self.panel = FloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: panelWidth, height: 220),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        self.panel.isOpaque = false
        self.panel.backgroundColor = .clear
        self.panel.hasShadow = true
        self.panel.level = .statusBar
        self.panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        self.panel.contentViewController = hostingController
        self.panel.isMovable = false

        super.init()

        if let button = statusItem.button {
            button.target = self
            button.action = #selector(togglePanel)
            button.sendAction(on: [.leftMouseDown, .rightMouseDown])
        }

        updateStatusButton()
        observeStore()
    }

    private func observeStore() {
        withObservationTracking {
            _ = store.providers
            _ = store.selectedProviderID
            _ = store.menuBarStyle
            _ = store.viewMode
            _ = store.isShowingConfig
            _ = store.isLoading
            _ = store.errorMessage
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateStatusButton()
                if self.panel.isVisible {
                    self.resizePinnedToTop()
                }
                self.observeStore()
            }
        }
    }

    private func updateStatusButton() {
        guard let button = statusItem.button else { return }
        button.image = MenuBarRenderer.render(
            providers: store.providers,
            selected: store.menuBarProvider,
            style: store.menuBarStyle
        )
        button.imagePosition = .imageOnly
    }

    @objc private func togglePanel() {
        if panel.isVisible {
            closePanel()
        } else {
            openPanel()
        }
    }

    private func openPanel() {
        guard let button = statusItem.button, let buttonWindow = button.window else { return }

        let buttonRectInWindow = button.convert(button.bounds, to: nil)
        let buttonRectOnScreen = buttonWindow.convertToScreen(buttonRectInWindow)
        let screen = buttonWindow.screen ?? NSScreen.main

        let contentSize = measuredContentSize()
        let topY = buttonRectOnScreen.minY - 6
        panelTopY = topY

        var originX = buttonRectOnScreen.midX - panelWidth / 2
        if let screen {
            let minX = screen.visibleFrame.minX + 8
            let maxX = screen.visibleFrame.maxX - panelWidth - 8
            originX = max(minX, min(originX, maxX))
        }

        let frame = NSRect(x: originX, y: topY - contentSize.height, width: panelWidth, height: contentSize.height)
        panel.setFrame(frame, display: true)
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        panel.makeKey()
        button.highlight(true)

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.12
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }

        installMonitors()
    }

    private func resizePinnedToTop() {
        // Wait one layout tick so SwiftUI finishes measuring the new view hierarchy.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.panel.isVisible else { return }
            let newHeight = self.measuredContentSize().height
            let topY = self.panelTopY ?? self.panel.frame.maxY
            var frame = self.panel.frame
            if abs(frame.height - newHeight) > 0.5 || abs(frame.maxY - topY) > 0.5 {
                frame.size.width = self.panelWidth
                frame.size.height = newHeight
                frame.origin.y = topY - newHeight
                self.panel.setFrame(frame, display: true, animate: false)
                self.panel.invalidateShadow()
            }
        }
    }

    private func measuredContentSize() -> CGSize {
        hostingController.view.layoutSubtreeIfNeeded()
        let fitting = hostingController.sizeThatFits(in: CGSize(width: panelWidth, height: 1000))
        return CGSize(width: panelWidth, height: max(80, ceil(fitting.height)))
    }

    private func closePanel() {
        removeMonitors()
        statusItem.button?.highlight(false)
        panel.orderOut(nil)
    }

    private func installMonitors() {
        removeMonitors()
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.closePanel()
            }
        }
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 { // Escape
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if self.store.isShowingConfig {
                        self.store.isShowingConfig = false
                    } else {
                        self.closePanel()
                    }
                }
                return nil
            }
            return event
        }
    }

    private func removeMonitors() {
        if let m = globalClickMonitor {
            NSEvent.removeMonitor(m)
            globalClickMonitor = nil
        }
        if let m = localKeyMonitor {
            NSEvent.removeMonitor(m)
            localKeyMonitor = nil
        }
    }
}

private final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
private enum MenuBarRenderer {
    private static let barHeight: CGFloat = 22

    static func render(
        providers: [ProviderQuota],
        selected: ProviderQuota?,
        style: MenuBarStyle
    ) -> NSImage {
        switch style {
        case .icon:
            return minimalMark(isLow: selected?.isLow ?? false)
        case .selected:
            if let p = selected {
                return iconAndPercentImage(items: [p])
            }
            return minimalMark(isLow: false)
        case .all:
            if !providers.isEmpty {
                return iconAndPercentImage(items: providers)
            }
            return minimalMark(isLow: false)
        case .bars:
            return levelBars(providers: providers)
        }
    }

    private static func menuBarFont() -> NSFont {
        if let paper = NSFont(name: "PaperMono-Medium", size: 11.5) {
            return paper
        }
        return NSFont.monospacedSystemFont(ofSize: 11.5, weight: .medium)
    }

    private static func iconAndPercentImage(items: [ProviderQuota]) -> NSImage {
        let font = menuBarFont()
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black,
        ]
        let iconSize: CGFloat = 13.5
        let iconTextGap: CGFloat = 4.5
        let itemGap: CGFloat = 10.0
        let padX: CGFloat = 2.0

        let measured: [(ProviderQuota, NSAttributedString, NSSize)] = items.map { p in
            let str = NSAttributedString(string: "\(p.headlineRemaining)%", attributes: attrs)
            return (p, str, str.size())
        }

        var totalW = padX * 2
        for (idx, entry) in measured.enumerated() {
            totalW += iconSize + iconTextGap + ceil(entry.2.width)
            if idx < measured.count - 1 {
                totalW += itemGap
            }
        }

        let size = NSSize(width: max(18, totalW), height: barHeight)
        let img = NSImage(size: size, flipped: false) { _ in
            var x = padX
            let capHeight = font.capHeight
            let baselineY = (barHeight - capHeight) / 2.0 - font.descender - 0.5
            let iconY = (barHeight - iconSize) / 2.0

            for (idx, entry) in measured.enumerated() {
                let (provider, attrStr, textSize) = entry
                if let icon = ProviderIcons.image(for: provider.id) {
                    icon.draw(in: NSRect(x: x, y: iconY, width: iconSize, height: iconSize))
                } else {
                    NSColor.black.setFill()
                    NSBezierPath(ovalIn: NSRect(x: x + 3, y: (barHeight - 6) / 2.0, width: 6, height: 6)).fill()
                }
                x += iconSize + iconTextGap

                let drawY = baselineY + font.descender
                attrStr.draw(at: NSPoint(x: x, y: drawY))
                x += ceil(textSize.width)

                if idx < measured.count - 1 {
                    x += itemGap
                }
            }
            return true
        }
        img.isTemplate = true
        return img
    }

    private static func minimalMark(isLow: Bool) -> NSImage {
        let size = NSSize(width: 18, height: barHeight)
        let img = NSImage(size: size, flipped: false) { _ in
            NSColor.black.setStroke()
            NSColor.black.setFill()

            let boxSize: CGFloat = 12.5
            let boxRect = NSRect(
                x: (size.width - boxSize) / 2.0,
                y: (barHeight - boxSize) / 2.0,
                width: boxSize,
                height: boxSize
            )
            let outer = NSBezierPath(roundedRect: boxRect, xRadius: 3.4, yRadius: 3.4)
            outer.lineWidth = 1.4
            outer.stroke()

            let dotSize: CGFloat = isLow ? 4.6 : 3.0
            let dotRect = NSRect(
                x: (size.width - dotSize) / 2.0,
                y: (barHeight - dotSize) / 2.0,
                width: dotSize,
                height: dotSize
            )
            NSBezierPath(ovalIn: dotRect).fill()
            return true
        }
        img.isTemplate = true
        return img
    }

    private static func levelBars(providers: [ProviderQuota]) -> NSImage {
        let items = Array(providers.prefix(4))
        let count = max(3, items.count)
        let barW: CGFloat = 2.4
        let gap: CGFloat = 2.0
        let totalW = CGFloat(count) * barW + CGFloat(count - 1) * gap + 4
        let size = NSSize(width: totalW, height: barHeight)

        let img = NSImage(size: size, flipped: false) { _ in
            let maxH: CGFloat = 11.0
            let baseY = (barHeight - maxH) / 2.0
            for i in 0..<count {
                let pct: CGFloat = i < items.count ? CGFloat(items[i].headlineRemaining) / 100.0 : 0.4
                let h = max(2.2, maxH * pct)
                let x = 2 + CGFloat(i) * (barW + gap)

                NSColor.black.withAlphaComponent(0.25).setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: baseY, width: barW, height: maxH), xRadius: 1, yRadius: 1).fill()

                NSColor.black.setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: baseY, width: barW, height: h), xRadius: 1, yRadius: 1).fill()
            }
            return true
        }
        img.isTemplate = true
        return img
    }
}
