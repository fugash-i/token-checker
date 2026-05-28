import SwiftUI
import AppKit

struct MenuBarLabel: View {
    let viewModel: UsageViewModel

    var body: some View {
        if let image = renderedImage {
            Image(nsImage: image)
        } else {
            Text("TC ⏳")
        }
    }

    private var renderedImage: NSImage? {
        let utilization = claudeUtilization
        let content = HStack(spacing: 4) {
            DonutChartView(
                value: utilization ?? 0,
                size: 20,
                lineWidth: 3,
                center: .sfSymbol("sparkles", scale: 0.48)
            )
            Text(percentLabel(utilization))
                .font(.system(size: 11, weight: .semibold))
        }
        .padding(.horizontal, 2)
        .foregroundStyle(Color.black)

        let renderer = ImageRenderer(content: content)
        let maxScale = NSScreen.screens.map(\.backingScaleFactor).max() ?? 2
        renderer.scale = max(maxScale, 3)
        guard let image = renderer.nsImage else { return nil }
        image.isTemplate = true
        return image
    }

    private var claudeUtilization: Double? {
        guard case .success(let usage) = viewModel.snapshot.claude else { return nil }
        return usage.fiveHour?.utilization
    }

    private func percentLabel(_ value: Double?) -> String {
        guard let v = value else { return "--%"}
        if v > 1.0 { return "100%+" }
        return "\(Int((max(0, v) * 100).rounded()))%"
    }
}
