import Foundation

enum CodexBarClientError: LocalizedError, Sendable {
    case cliNotFound
    case executionFailed(Int32, String)
    case emptyOutput

    var errorDescription: String? {
        switch self {
        case .cliNotFound:
            return "CodexBarCLI not found"
        case .executionFailed(let code, let detail):
            return detail.isEmpty ? "CLI exit \(code)" : detail
        case .emptyOutput:
            return "Empty CLI output"
        }
    }
}

struct CodexBarClient: Sendable {
    private static var candidatePaths: [String] {
        var paths: [String] = []
        let bundled = (Bundle.main.bundlePath as NSString)
            .appendingPathComponent("Contents/Helpers/CodexBarCLI")
        paths.append(bundled)
        paths.append("/opt/homebrew/bin/codexbar")
        paths.append("/usr/local/bin/codexbar")
        paths.append("/Applications/CodexBar.app/Contents/Helpers/CodexBarCLI")
        return paths
    }

    func fetchQuotas() async throws -> [ProviderQuota] {
        guard let cliPath = Self.candidatePaths.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
            throw CodexBarClientError.cliNotFound
        }

        let data = try await runCLI(path: cliPath, arguments: ["usage", "--json"])
        let entries = try JSONDecoder().decode([CLIProviderEntry].self, from: data)
        let now = Date()

        // Sort so Antigravity / lowest remaining appear cleanly, keeping deterministic order.
        let order = ["antigravity", "claude", "codex", "cursor", "gemini", "copilot"]
        let mapped = entries.compactMap { $0.toProviderQuota(now: now) }
        return mapped.sorted { a, b in
            let ia = order.firstIndex(of: a.id) ?? Int.max
            let ib = order.firstIndex(of: b.id) ?? Int.max
            if ia != ib { return ia < ib }
            return a.displayName < b.displayName
        }
    }

    private func runCLI(path: String, arguments: [String]) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: path)
                process.arguments = arguments

                let stdout = Pipe()
                let stderr = Pipe()
                process.standardOutput = stdout
                process.standardError = stderr

                do {
                    try process.run()
                } catch {
                    continuation.resume(throwing: error)
                    return
                }

                let outData = stdout.fileHandleForReading.readDataToEndOfFile()
                let errData = stderr.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()

                if process.terminationStatus != 0 && outData.isEmpty {
                    let msg = String(data: errData, encoding: .utf8)?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    continuation.resume(throwing: CodexBarClientError.executionFailed(process.terminationStatus, msg))
                    return
                }

                // Extract JSON array payload even if any warning line precedes '['
                if let start = outData.firstIndex(of: UInt8(ascii: "[")) {
                    continuation.resume(returning: outData.subdata(in: start..<outData.endIndex))
                } else if !outData.isEmpty {
                    continuation.resume(returning: outData)
                } else {
                    continuation.resume(throwing: CodexBarClientError.emptyOutput)
                }
            }
        }
    }
}
