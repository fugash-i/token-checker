import SwiftUI

enum DonutCenter {
    case none
    case sfSymbol(String, scale: CGFloat = 0.48)
}

struct DonutChartView: View {
    let value: Double
    var size: CGFloat = 18
    var lineWidth: CGFloat = 4
    var center: DonutCenter = .none

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.gray.opacity(0.3), lineWidth: lineWidth)
                .frame(width: size - lineWidth, height: size - lineWidth)
            Circle()
                .trim(from: 0, to: clamped)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .frame(width: size - lineWidth, height: size - lineWidth)
                .rotationEffect(.degrees(-90))
            centerContent
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private var centerContent: some View {
        switch center {
        case .none:
            EmptyView()
        case .sfSymbol(let name, let scale):
            Image(systemName: name)
                .font(.system(size: size * scale, weight: .semibold))
                .foregroundStyle(.primary)
        }
    }

    private var clamped: Double { min(max(value, 0), 1) }
    private var color: Color {
        if value < 0.7 { return .green }
        if value < 0.85 { return .orange }
        return .red
    }
}
