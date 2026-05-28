import SwiftUI
import AppKit

@main
struct TokenCheckerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var viewModel = UsageViewModel()
    @StateObject private var launchAtLogin = LaunchAtLoginStore()

    var body: some Scene {
        MenuBarExtra {
            UsagePopoverView(viewModel: viewModel, launchAtLogin: launchAtLogin)
                .onAppear {
                    launchAtLogin.refresh()
                    appDelegate.shutdownHandler = viewModel.makeShutdownHandler()
                }
        } label: {
            MenuBarLabel(viewModel: viewModel)
                .task(id: viewModel.pollingConfig) {
                    await viewModel.runPollingLoop()
                }
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var shutdownHandler: (@Sendable () async -> Void)?

    nonisolated func applicationWillTerminate(_ notification: Notification) {
        let handler = MainActor.assumeIsolated { shutdownHandler }
        guard let handler else { return }
        let semaphore = DispatchSemaphore(value: 0)
        Task.detached {
            await handler()
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 2.0)
    }
}
