import Foundation
import Observation
import OSLog

struct PollingConfig: Equatable {
    let interval: PollingInterval
    let quietHoursEnabled: Bool
    let quietHoursStart: Int
    let quietHoursEnd: Int
}

@MainActor
@Observable
final class UsageViewModel {
    private nonisolated let provider: UsageProvider

    var snapshot: UsageSnapshot = .empty
    var fetchError: DomainError? = nil   // 直前のフェッチエラー (nil = 正常)
    var isLoading: Bool = false
    var pollingInterval: PollingInterval {
        didSet { UserDefaults.standard.set(pollingInterval.rawValue, forKey: Self.intervalKey) }
    }
    var quietHoursEnabled: Bool {
        didSet { UserDefaults.standard.set(quietHoursEnabled, forKey: Self.quietHoursEnabledKey) }
    }
    var quietHoursStart: Int {
        didSet { UserDefaults.standard.set(quietHoursStart, forKey: Self.quietHoursStartKey) }
    }
    var quietHoursEnd: Int {
        didSet { UserDefaults.standard.set(quietHoursEnd, forKey: Self.quietHoursEndKey) }
    }

    var isInQuietHours: Bool {
        guard quietHoursEnabled else { return false }
        let h = Calendar.current.component(.hour, from: Date())
        if quietHoursStart < quietHoursEnd {
            return h >= quietHoursStart && h < quietHoursEnd
        } else {
            return h >= quietHoursStart || h < quietHoursEnd
        }
    }

    var effectiveInterval: PollingInterval {
        isInQuietHours ? .min30 : pollingInterval
    }

    var pollingConfig: PollingConfig {
        PollingConfig(
            interval: pollingInterval,
            quietHoursEnabled: quietHoursEnabled,
            quietHoursStart: quietHoursStart,
            quietHoursEnd: quietHoursEnd
        )
    }

    init(provider: UsageProvider = ClaudeUsageProvider()) {
        self.provider = provider
        self.pollingInterval = {
            let raw = UserDefaults.standard.integer(forKey: Self.intervalKey)
            return PollingInterval(rawValue: raw) ?? .default
        }()
        self.quietHoursEnabled = UserDefaults.standard.bool(forKey: Self.quietHoursEnabledKey)
        self.quietHoursStart = {
            let v = UserDefaults.standard.integer(forKey: Self.quietHoursStartKey)
            return v == 0 ? 22 : v
        }()
        self.quietHoursEnd = {
            let v = UserDefaults.standard.integer(forKey: Self.quietHoursEndKey)
            return v == 0 ? 8 : v
        }()
    }

    func runPollingLoop() async {
        await refresh()
        while !Task.isCancelled {
            do {
                try await Task.sleep(nanoseconds: UInt64(effectiveInterval.seconds * 1_000_000_000))
            } catch {
                return
            }
            await refresh()
        }
    }

    nonisolated func makeShutdownHandler() -> @Sendable () async -> Void {
        let p = provider
        return { await p.shutdown() }
    }

    func refresh() async {
        isLoading = true
        defer { isLoading = false }
        switch await fetchClaude() {
        case .success(let usage):
            snapshot = UsageSnapshot(claude: .success(usage), fetchedAt: Date())
            fetchError = nil
        case .failure(let err):
            snapshot = UsageSnapshot(claude: snapshot.claude, fetchedAt: Date())
            fetchError = err
        }
    }

    private func fetchClaude() async -> Result<ServiceUsage, DomainError> {
        do {
            return .success(try await provider.fetch())
        } catch let err as DomainError {
            Logger.claude.error("fetch failed: \(err.localizedDescription)")
            return .failure(err)
        } catch {
            return .failure(.network(error.localizedDescription))
        }
    }

    func openClaudeLogin() {
        let script = """
        tell application "Terminal"
            activate
            do script "claude login"
        end tell
        """
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", script]
        do { try process.run() } catch {
            Logger.ui.error("login spawn failed: \(error.localizedDescription)")
        }
    }

    // MARK: - UserDefaults keys

    private static let intervalKey          = "pollingInterval"
    private static let quietHoursEnabledKey = "quietHoursEnabled"
    private static let quietHoursStartKey   = "quietHoursStart"
    private static let quietHoursEndKey     = "quietHoursEnd"
}
