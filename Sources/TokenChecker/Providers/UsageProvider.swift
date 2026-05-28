import Foundation

protocol UsageProvider: Sendable {
    func fetch() async throws -> ServiceUsage
    func shutdown() async
}

extension UsageProvider {
    func shutdown() async {}
}
