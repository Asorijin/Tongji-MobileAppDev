import Foundation

public protocol CardTextExtractor {
    func extractText(from imageData: Data) async throws -> String
    /// 完整 OCR 结果（原文 + 文本块包围盒）。确认页需要包围盒做卡面高亮。
    func extract(from imageData: Data) async throws -> OCRResult
}

public extension CardTextExtractor {
    /// 只返回文本的实现自动获得空包围盒列表，保持向后兼容。
    func extract(from imageData: Data) async throws -> OCRResult {
        OCRResult(rawText: try await extractText(from: imageData), blocks: [])
    }
}
