import XCTest
@testable import MicroStep

final class PosterRendererTests: XCTestCase {
    func testPosterHasExpectedSizeAndIsNotBlank() {
        let image = PosterRenderer.make(
            personaName: "熬夜备考学生",
            dateRange: "11月27日 – 12月10日",
            insight: "这周有 7 天过了 0 点才睡，平均睡眠 5.6 小时。睡眠债会直接压低白天的注意力和情绪。",
            streak: 14,
            averageSleep: 5.6,
            averageSteps: 3300,
            completedCount: 0
        )
        XCTAssertEqual(image.size.width, PosterRenderer.size.width)
        XCTAssertEqual(image.size.height, PosterRenderer.size.height)
        XCTAssertNotNil(image.cgImage)

        // 抽样若干像素，确认不是纯色块（Core Image 背景确实渲染了）
        guard let cg = image.cgImage,
              let data = cg.dataProvider?.data,
              let pointer = CFDataGetBytePtr(data) else {
            return XCTFail("无法读取渲染结果")
        }
        let bytesPerRow = cg.bytesPerRow
        var colors = Set<UInt32>()
        for y in stride(from: 0, to: cg.height, by: 120) {
            for x in stride(from: 0, to: cg.width, by: 120) {
                let offset = y * bytesPerRow + x * 4
                let value = UInt32(pointer[offset]) << 16 | UInt32(pointer[offset + 1]) << 8 | UInt32(pointer[offset + 2])
                colors.insert(value)
            }
        }
        XCTAssertGreaterThan(colors.count, 8, "海报只有极少数颜色，可能没画出来")
    }
}
