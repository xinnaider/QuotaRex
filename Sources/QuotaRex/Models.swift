import Foundation

enum ViewMode: String, CaseIterable, Sendable {
    case list = "01"
    case capsules = "02"
}

enum MenuBarStyle: String, CaseIterable, Sendable {
    case icon = "Icon"
    case selected = "Selected"
    case all = "All"
    case bars = "Bars"
}

struct QuotaWindow: Identifiable, Hashable, Sendable {
    let id: String
    let group: String?
    let label: String
    let remaining: Int
    let reset: String?
    let isLow: Bool

    var isUnused: Bool {
        remaining == 100 && reset == nil
    }
}

struct ProviderQuota: Identifiable, Hashable, Sendable {
    let id: String
    let displayName: String
    let shortCode: String
    let plan: String?
    let windows: [QuotaWindow]
    let updatedAt: Date

    var isLow: Bool {
        windows.contains(where: \.isLow)
    }

    var headlineWindow: QuotaWindow {
        if let urgent = windows.min(by: { $0.remaining < $1.remaining }),
           urgent.remaining <= 20
        {
            return urgent
        }
        return windows.first ?? QuotaWindow(id: "empty", group: nil, label: "5h", remaining: 100, reset: nil, isLow: false)
    }

    var headlineRemaining: Int { headlineWindow.remaining }
    var headlineReset: String? { headlineWindow.reset }
    var isHeadlineUnused: Bool { headlineWindow.isUnused }
}

// MARK: - CodexBarCLI JSON Decoding

struct CLIProviderEntry: Decodable, Sendable {
    let provider: String
    let source: String?
    let error: CLIErrorValue?
    let rateWindowLabels: CLIRateWindowLabels?
    let usage: CLIUsage?
}

struct CLIRateWindowLabels: Decodable, Sendable {
    let primary: String?
    let secondary: String?
    let tertiary: String?
}

struct CLIUsage: Decodable, Sendable {
    let primary: CLIRateWindow?
    let secondary: CLIRateWindow?
    let tertiary: CLIRateWindow?
    let extraRateWindows: [CLIExtraRateWindow]?
    let loginMethod: String?
    let accountEmail: String?
}

struct CLIExtraRateWindow: Decodable, Sendable {
    let id: String?
    let title: String?
    let window: CLIRateWindow?
}

struct CLIRateWindow: Decodable, Sendable {
    let usedPercent: Double?
    let windowMinutes: Int?
    let resetsAt: String?
    let resetDescription: String?
}

enum CLIErrorValue: Decodable, Sendable {
    case string(String)
    case object(String)

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let s = try? container.decode(String.self) {
            self = .string(s)
        } else if let dict = try? container.decode([String: String].self) {
            self = .object(dict["message"] ?? dict["description"] ?? "error")
        } else {
            self = .object("error")
        }
    }
}

// MARK: - Mapping & Formatting

extension CLIProviderEntry {
    func toProviderQuota(now: Date = .now) -> ProviderQuota? {
        guard let usage else { return nil }

        let id = provider.lowercased()
        var windows: [QuotaWindow] = []
        var seenKeys: Set<String> = []

        func appendUnique(_ w: QuotaWindow) {
            let key = w.label.lowercased()
            guard seenKeys.insert(key).inserted else { return }
            windows.append(w)
        }

        // For providers whose extraRateWindows already supply the complete grouped summary
        // (e.g. Antigravity: Gemini 5h/7d + Claude 5h/7d), prefer those in order to avoid duplicates.
        let extras = usage.extraRateWindows ?? []
        let hasFullGroupedSummary = id == "antigravity" && extras.count >= 2

        if !hasFullGroupedSummary {
            if let primary = usage.primary, let used = primary.usedPercent {
                let rem = clampRemaining(used)
                let label = windowLabel(apiLabel: rateWindowLabels?.primary, windowMinutes: primary.windowMinutes, fallback: "5h")
                let reset = ResetFormatter.format(resetsAt: primary.resetsAt, description: primary.resetDescription, now: now)
                appendUnique(QuotaWindow(id: "primary", group: inferGroup(label), label: label, remaining: rem, reset: reset, isLow: rem <= 25))
            }

            if let secondary = usage.secondary, let used = secondary.usedPercent {
                let rem = clampRemaining(used)
                let label = windowLabel(apiLabel: rateWindowLabels?.secondary, windowMinutes: secondary.windowMinutes, fallback: "7d")
                let reset = ResetFormatter.format(resetsAt: secondary.resetsAt, description: secondary.resetDescription, now: now)
                appendUnique(QuotaWindow(id: "secondary", group: inferGroup(label), label: label, remaining: rem, reset: reset, isLow: rem <= 20))
            }

            if let tertiary = usage.tertiary, let used = tertiary.usedPercent {
                let rem = clampRemaining(used)
                let label = windowLabel(apiLabel: rateWindowLabels?.tertiary, windowMinutes: tertiary.windowMinutes, fallback: "7d")
                let reset = ResetFormatter.format(resetsAt: tertiary.resetsAt, description: tertiary.resetDescription, now: now)
                appendUnique(QuotaWindow(id: "tertiary", group: inferGroup(label), label: label, remaining: rem, reset: reset, isLow: rem <= 20))
            }
        }

        for (idx, extra) in extras.enumerated() {
            guard let w = extra.window, let used = w.usedPercent else { continue }
            let rem = clampRemaining(used)
            let label = windowLabel(apiLabel: extra.title, windowMinutes: w.windowMinutes, fallback: "7d")
            let reset = ResetFormatter.format(resetsAt: w.resetsAt, description: w.resetDescription, now: now)
            appendUnique(QuotaWindow(id: extra.id ?? "extra-\(idx)", group: inferGroup(label), label: label, remaining: rem, reset: reset, isLow: rem <= 20))
        }

        guard !windows.isEmpty else { return nil }

        return ProviderQuota(
            id: id,
            displayName: Self.prettyName(for: id),
            shortCode: Self.shortCode(for: id),
            plan: Self.prettyPlan(usage.loginMethod, providerID: id),
            windows: windows,
            updatedAt: now
        )
    }

    private func clampRemaining(_ usedPercent: Double) -> Int {
        max(0, min(100, Int((100.0 - usedPercent).rounded())))
    }

    private func inferGroup(_ label: String) -> String? {
        let lower = label.lowercased()
        if lower.contains("gemini") { return "gemini" }
        if lower.contains("claude") || lower.contains("gpt") { return "claude" }
        return nil
    }

    private func durationTag(_ minutes: Int?) -> String? {
        guard let mins = minutes else { return nil }
        if mins == 300 { return "5h" }
        if mins == 7200 { return "5d" }
        if mins == 10080 { return "7d" }
        if mins >= 40000 { return "30d" }
        if mins >= 1440 { return "\(mins / 1440)d" }
        if mins >= 60 { return "\(mins / 60)h" }
        return "\(mins)m"
    }

    private func windowLabel(apiLabel: String?, windowMinutes: Int?, fallback: String) -> String {
        let dur = durationTag(windowMinutes)
        if let raw = apiLabel?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty {
            let lower = raw.lowercased()
            if lower == "session" { return dur ?? "5h" }
            if lower == "weekly" { return dur ?? "7d" }
            if lower == "monthly" { return dur ?? "30d" }
            if lower.contains("gemini") {
                return dur.map { "Gemini \($0)" } ?? "Gemini"
            }
            if lower.contains("claude") {
                return dur.map { "Claude \($0)" } ?? "Claude"
            }
            if let dur, !lower.contains(dur) {
                return "\(raw) \(dur)"
            }
            return raw
        }
        return dur ?? fallback
    }

    static func prettyName(for id: String) -> String {
        switch id {
        case "antigravity": return "Antigravity"
        case "claude": return "Claude"
        case "codex": return "Codex"
        case "cursor": return "Cursor"
        case "gemini": return "Gemini"
        case "copilot": return "Copilot"
        case "grok": return "Grok"
        case "vertexai": return "Vertex AI"
        case "openrouter": return "OpenRouter"
        default: return id.prefix(1).uppercased() + id.dropFirst()
        }
    }

    static func shortCode(for id: String) -> String {
        switch id {
        case "antigravity": return "AGY"
        case "claude": return "CLD"
        case "codex": return "CDX"
        case "cursor": return "CRS"
        case "gemini": return "GEM"
        case "copilot": return "CPL"
        case "grok": return "GRK"
        default: return String(id.prefix(3)).uppercased()
        }
    }

    static func prettyPlan(_ raw: String?, providerID: String) -> String? {
        guard let raw, !raw.isEmpty else {
            return providerID == "antigravity" ? "AI Ultra" : nil
        }
        switch raw.lowercased() {
        case "plus": return "Plus"
        case "pro": return "Pro"
        case "max": return "Max"
        case "ultra": return "AI Ultra"
        default: return raw
        }
    }
}

enum ResetFormatter {
    static func format(resetsAt: String?, description: String?, now: Date = .now) -> String? {
        if let resetsAt, let target = parseISO8601(resetsAt) {
            let seconds = max(0, Int(target.timeIntervalSince(now)))
            return compactDuration(seconds: seconds)
        }

        if let desc = description, !desc.isEmpty {
            if let match = extractHoursMinutes(from: desc) {
                return match
            }
            if let dayMatch = extractDaysRemaining(from: desc) {
                return dayMatch
            }
        }
        return nil
    }

    private static func parseISO8601(_ str: String) -> Date? {
        let f1 = ISO8601DateFormatter()
        f1.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f1.date(from: str) { return d }
        let f2 = ISO8601DateFormatter()
        f2.formatOptions = [.withInternetDateTime]
        return f2.date(from: str)
    }

    private static func compactDuration(seconds: Int) -> String {
        let mins = seconds / 60
        let hours = mins / 60
        let days = hours / 24
        if days >= 1 {
            let remHours = hours % 24
            return remHours > 0 ? "\(days)d\(remHours)h" : "\(days)d"
        }
        if hours >= 1 {
            let remMins = mins % 60
            return String(format: "%dh%02dm", hours, remMins)
        }
        return "\(max(1, mins))m"
    }

    private static func extractHoursMinutes(from text: String) -> String? {
        let lower = text.lowercased()
        let pattern = #"(\d+)\s*(?:hours?|h)\s*,?\s*(\d+)\s*(?:minutes?|m)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: lower, range: NSRange(lower.startIndex..., in: lower)),
              let r1 = Range(m.range(at: 1), in: lower),
              let r2 = Range(m.range(at: 2), in: lower),
              let h = Int(lower[r1]),
              let min = Int(lower[r2])
        else { return nil }
        return String(format: "%dh%02dm", h, min)
    }

    private static func extractDaysRemaining(from text: String) -> String? {
        let lower = text.lowercased()
        let pattern = #"day\s+(\d+)\s+of\s+(\d+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: lower, range: NSRange(lower.startIndex..., in: lower)),
              let r1 = Range(m.range(at: 1), in: lower),
              let r2 = Range(m.range(at: 2), in: lower),
              let cur = Int(lower[r1]),
              let total = Int(lower[r2])
        else { return nil }
        return "\(max(1, total - cur))d"
    }
}
