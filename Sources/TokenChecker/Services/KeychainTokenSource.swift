import Foundation

struct KeychainTokenSource: Sendable {
    static let serviceName = "Claude Code-credentials"

    func readAccessToken() async throws -> String {
        let username = ProcessInfo.processInfo.environment["USER"] ?? NSUserName()

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        process.arguments = [
            "find-generic-password",
            "-a", username,
            "-s", Self.serviceName,
            "-w",
        ]

        let stdoutPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = FileHandle.nullDevice

        do {
            try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
                process.terminationHandler = { _ in cont.resume() }
                do {
                    try process.run()
                } catch {
                    process.terminationHandler = nil
                    cont.resume(throwing: DomainError.keychainTokenMissing)
                }
            }
        } catch {
            throw DomainError.keychainTokenMissing
        }

        guard process.terminationStatus == 0 else {
            throw DomainError.keychainTokenMissing
        }

        let data = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        let payload: KeychainPayload
        do {
            payload = try JSONDecoder().decode(KeychainPayload.self, from: data)
        } catch {
            throw DomainError.decoding("Keychain payload: \(error.localizedDescription)")
        }

        guard let token = payload.claudeAiOauth?.accessToken, !token.isEmpty else {
            throw DomainError.keychainTokenMissing
        }
        return token
    }
}

private struct KeychainPayload: Decodable {
    let claudeAiOauth: OAuth?

    struct OAuth: Decodable {
        let accessToken: String?

        enum CodingKeys: String, CodingKey {
            case accessToken = "accessToken"
        }
    }

    enum CodingKeys: String, CodingKey {
        case claudeAiOauth = "claudeAiOauth"
    }
}
