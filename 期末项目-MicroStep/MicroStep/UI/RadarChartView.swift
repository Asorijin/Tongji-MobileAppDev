import SwiftUI

/// 五维健康雷达图：Core Graphics（Canvas）绘制，不依赖第三方图表库。
struct RadarChartView: View {
    let axes: [HealthMetrics.RadarAxis]
    var accent: Color = Theme.mint

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = side / 2 - 34

            Canvas { context, _ in
                guard axes.count >= 3 else { return }
                let step = 2 * Double.pi / Double(axes.count)

                // 网格
                for level in 1...4 {
                    let scale = Double(level) / 4.0
                    var path = Path()
                    for index in axes.indices {
                        let angle = -Double.pi / 2 + step * Double(index)
                        let point = CGPoint(
                            x: center.x + CGFloat(cos(angle)) * radius * scale,
                            y: center.y + CGFloat(sin(angle)) * radius * scale
                        )
                        if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                    }
                    path.closeSubpath()
                    context.stroke(path, with: .color(.white.opacity(level == 4 ? 0.28 : 0.12)), lineWidth: level == 4 ? 1.5 : 1)
                }

                // 轴线
                for index in axes.indices {
                    let angle = -Double.pi / 2 + step * Double(index)
                    var path = Path()
                    path.move(to: center)
                    path.addLine(to: CGPoint(
                        x: center.x + CGFloat(cos(angle)) * radius,
                        y: center.y + CGFloat(sin(angle)) * radius
                    ))
                    context.stroke(path, with: .color(.white.opacity(0.10)), lineWidth: 1)
                }

                // 数据面
                var dataPath = Path()
                var points: [CGPoint] = []
                for (index, axis) in axes.enumerated() {
                    let angle = -Double.pi / 2 + step * Double(index)
                    let value = CGFloat(max(min(axis.value, 1), 0.02))
                    let point = CGPoint(
                        x: center.x + CGFloat(cos(angle)) * radius * value,
                        y: center.y + CGFloat(sin(angle)) * radius * value
                    )
                    points.append(point)
                    if index == 0 { dataPath.move(to: point) } else { dataPath.addLine(to: point) }
                }
                dataPath.closeSubpath()
                context.fill(dataPath, with: .color(accent.opacity(0.32)))
                context.stroke(dataPath, with: .color(accent), lineWidth: 2.5)

                for point in points {
                    let dot = Path(ellipseIn: CGRect(x: point.x - 4, y: point.y - 4, width: 8, height: 8))
                    context.fill(dot, with: .color(accent))
                }
            }

            // 轴标签
            ForEach(Array(axes.enumerated()), id: \.element.id) { index, axis in
                let angle = -Double.pi / 2 + (2 * Double.pi / Double(axes.count)) * Double(index)
                let labelRadius = radius + 18
                Text(axis.name)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .position(
                        x: center.x + CGFloat(cos(angle)) * labelRadius,
                        y: center.y + CGFloat(sin(angle)) * labelRadius
                    )
            }
        }
        .accessibilityIdentifier("radar-chart")
    }
}
