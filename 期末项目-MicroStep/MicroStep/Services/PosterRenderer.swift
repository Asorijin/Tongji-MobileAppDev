import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

/// 周报海报：Core Image 做底色（渐变 + 径向光斑 + 高斯模糊），Core Graphics 负责排版。
enum PosterRenderer {
    static let size = CGSize(width: 1080, height: 1440)
    private static let context = CIContext(options: [.useSoftwareRenderer: false])

    static func make(
        personaName: String,
        dateRange: String,
        insight: String,
        streak: Int,
        averageSleep: Double,
        averageSteps: Int,
        completedCount: Int
    ) -> UIImage {
        let background = renderBackground()
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            background.draw(in: CGRect(origin: .zero, size: size))

            let cg = ctx.cgContext
            let margin: CGFloat = 80
            let contentWidth = size.width - margin * 2

            // 顶部小标签
            draw("微步 · 本周健康周报", at: CGPoint(x: margin, y: 110), font: .systemFont(ofSize: 30, weight: .semibold), color: UIColor.white.withAlphaComponent(0.75))

            // 主标题
            draw(personaName, at: CGPoint(x: margin, y: 170), font: .systemFont(ofSize: 64, weight: .bold), color: .white)
            draw(dateRange, at: CGPoint(x: margin, y: 258), font: .systemFont(ofSize: 28), color: UIColor.white.withAlphaComponent(0.6))

            // 三个数字卡片
            let cards: [(String, String)] = [
                ("连续打卡", "\(streak) 天"),
                ("平均睡眠", String(format: "%.1f h", averageSleep)),
                ("日均步数", "\(averageSteps)"),
            ]
            let cardTop: CGFloat = 340
            let cardHeight: CGFloat = 190
            let gap: CGFloat = 24
            let cardWidth = (contentWidth - gap * 2) / 3
            for (index, card) in cards.enumerated() {
                let rect = CGRect(x: margin + CGFloat(index) * (cardWidth + gap), y: cardTop, width: cardWidth, height: cardHeight)
                let path = UIBezierPath(roundedRect: rect, cornerRadius: 28)
                UIColor.white.withAlphaComponent(0.12).setFill()
                path.fill()

                draw(card.0, at: CGPoint(x: rect.minX + 24, y: rect.minY + 28), font: .systemFont(ofSize: 24), color: UIColor.white.withAlphaComponent(0.65))
                draw(card.1, at: CGPoint(x: rect.minX + 24, y: rect.minY + 78), font: .systemFont(ofSize: 46, weight: .bold), color: .white)
            }

            // 解读正文
            let bodyRect = CGRect(x: margin, y: 600, width: contentWidth, height: 520)
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 12
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 34),
                .foregroundColor: UIColor.white.withAlphaComponent(0.92),
                .paragraphStyle: paragraph,
            ]
            (insight as NSString).draw(in: bodyRect, withAttributes: attributes)

            // 底部
            cg.setStrokeColor(UIColor.white.withAlphaComponent(0.25).cgColor)
            cg.setLineWidth(2)
            cg.move(to: CGPoint(x: margin, y: 1220))
            cg.addLine(to: CGPoint(x: margin + contentWidth, y: 1220))
            cg.strokePath()

            draw("本周完成建议 \(completedCount) 次 · 数据来自你的本地记录", at: CGPoint(x: margin, y: 1260), font: .systemFont(ofSize: 26), color: UIColor.white.withAlphaComponent(0.6))
            draw("微步 MicroStep", at: CGPoint(x: margin, y: 1320), font: .systemFont(ofSize: 30, weight: .semibold), color: UIColor.white.withAlphaComponent(0.85))
        }
    }

    // MARK: - Core Image 背景

    private static func renderBackground() -> UIImage {
        let extent = CGRect(origin: .zero, size: size)

        let gradient = CIFilter.linearGradient()
        gradient.point0 = CGPoint(x: 0, y: size.height)
        gradient.point1 = CGPoint(x: size.width, y: 0)
        gradient.color0 = CIColor(red: 0.05, green: 0.11, blue: 0.16)
        gradient.color1 = CIColor(red: 0.10, green: 0.26, blue: 0.24)
        guard let base = gradient.outputImage?.cropped(to: extent) else {
            return UIColor(red: 0.05, green: 0.11, blue: 0.16, alpha: 1).image(size: size)
        }

        let glow = CIFilter.radialGradient()
        glow.center = CGPoint(x: size.width * 0.82, y: size.height * 0.18)
        glow.radius0 = 0
        glow.radius1 = 620
        glow.color0 = CIColor(red: 0.35, green: 0.85, blue: 0.62, alpha: 0.55)
        glow.color1 = CIColor(red: 0, green: 0, blue: 0, alpha: 0)

        let glow2 = CIFilter.radialGradient()
        glow2.center = CGPoint(x: size.width * 0.12, y: size.height * 0.78)
        glow2.radius0 = 0
        glow2.radius1 = 520
        glow2.color0 = CIColor(red: 0.25, green: 0.55, blue: 0.85, alpha: 0.45)
        glow2.color1 = CIColor(red: 0, green: 0, blue: 0, alpha: 0)

        var combined = base
        for filter in [glow, glow2] {
            if let overlay = filter.outputImage?.cropped(to: extent) {
                combined = overlay.composited(over: combined)
            }
        }
        if let blurred = CIFilter(name: "CIGaussianBlur", parameters: [kCIInputImageKey: combined, kCIInputRadiusKey: 40])?.outputImage {
            combined = blurred.cropped(to: extent)
        }

        guard let cgImage = context.createCGImage(combined, from: extent) else {
            return UIColor(red: 0.05, green: 0.11, blue: 0.16, alpha: 1).image(size: size)
        }
        return UIImage(cgImage: cgImage)
    }

    private static func draw(_ text: String, at point: CGPoint, font: UIFont, color: UIColor) {
        (text as NSString).draw(at: point, withAttributes: [.font: font, .foregroundColor: color])
    }
}

private extension UIColor {
    func image(size: CGSize) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { ctx in
            setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }
}
