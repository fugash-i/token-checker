import Foundation

struct RateLimit: Equatable, Sendable {
    /// 0.0〜1.0+。1.0 で 100% 使用。API 仕様上 1.0 を超えることがある。
    let utilization: Double
    let resetsAt: Date

    var percent: Int { Int((utilization * 100).rounded()) }
}

struct ServiceUsage: Equatable, Sendable {
    let fiveHour: RateLimit?
    let weekly: RateLimit?
    let weeklySonnet: RateLimit?
}

struct UsageSnapshot: Equatable, Sendable {
    let claude: Result<ServiceUsage, DomainError>?
    let fetchedAt: Date

    static let empty = UsageSnapshot(claude: nil, fetchedAt: .distantPast)
}
