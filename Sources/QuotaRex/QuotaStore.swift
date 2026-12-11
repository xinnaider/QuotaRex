import Foundation
import Observation

@MainActor
@Observable
final class QuotaStore {
    var providers: [ProviderQuota] = []
    var isLoading = false
    var errorMessage: String?
    var selectedProviderID: String?
    var isShowingConfig = false

    var viewMode: ViewMode {
        didSet {
            UserDefaults.standard.set(viewMode.rawValue, forKey: Self.modeKey)
        }
    }

    var menuBarStyle: MenuBarStyle {
        didSet {
            UserDefaults.standard.set(menuBarStyle.rawValue, forKey: Self.menuBarKey)
        }
    }

    var refreshIntervalMinutes: Int {
        didSet {
            UserDefaults.standard.set(refreshIntervalMinutes, forKey: Self.intervalKey)
            restartPollingTimer()
        }
    }

    private static let modeKey = "QuotaRex.viewMode"
    private static let menuBarKey = "QuotaRex.menuBarStyle"
    private static let intervalKey = "QuotaRex.refreshIntervalMinutes"
    private let client = CodexBarClient()
    private var refreshTask: Task<Void, Never>?
    private var pollingTask: Task<Void, Never>?

    init() {
        if let saved = UserDefaults.standard.string(forKey: Self.modeKey),
           let mode = ViewMode(rawValue: saved)
        {
            self.viewMode = mode
        } else {
            self.viewMode = .list
        }
        if let savedBar = UserDefaults.standard.string(forKey: Self.menuBarKey),
           let style = MenuBarStyle(rawValue: savedBar)
        {
            self.menuBarStyle = style
        } else {
            self.menuBarStyle = .icon
        }
        let savedInterval = UserDefaults.standard.integer(forKey: Self.intervalKey)
        self.refreshIntervalMinutes = [1, 3, 5].contains(savedInterval) ? savedInterval : 3

        refresh()
        restartPollingTimer()
    }

    var selectedProvider: ProviderQuota? {
        if let id = selectedProviderID, let match = providers.first(where: { $0.id == id }) {
            return match
        }
        return providers.first
    }

    var menuBarProvider: ProviderQuota? {
        selectedProvider
    }

    func refresh() {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            guard let self else { return }
            self.isLoading = true
            defer { self.isLoading = false }
            do {
                let result = try await self.client.fetchQuotas()
                if !Task.isCancelled {
                    self.providers = result
                    self.errorMessage = nil
                    if self.selectedProviderID == nil || !result.contains(where: { $0.id == self.selectedProviderID }) {
                        self.selectedProviderID = result.first?.id
                    }
                }
            } catch {
                if !Task.isCancelled {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func openInCapsules(_ providerID: String) {
        selectedProviderID = providerID
        isShowingConfig = false
        viewMode = .capsules
    }

    private func restartPollingTimer() {
        pollingTask?.cancel()
        let seconds = max(60, refreshIntervalMinutes * 60)
        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(seconds))
                if Task.isCancelled { break }
                self?.refresh()
            }
        }
    }
}
