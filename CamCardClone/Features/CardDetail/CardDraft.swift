import Foundation
import SwiftUI

/// 名片编辑草稿：既用于新识别名片的确认，也用于已有名片的编辑。
struct CardDraft {
    var card: BusinessCard
    var rawOCRText: String?
    var originalImageData: Data?
    var processedImageData: Data?
    /// OCR 文本块（含归一化包围盒），用于确认页卡面高亮；不随名片持久化。
    var ocrBlocks: [OCRTextBlock]
    /// 边界确认页最终采用的四角，保存时写入 `BusinessCard.quad`。
    var quad: CardQuad?

    init(card: BusinessCard = BusinessCard(), rawOCRText: String? = nil,
         originalImageData: Data? = nil, processedImageData: Data? = nil,
         ocrBlocks: [OCRTextBlock] = [], quad: CardQuad? = nil) {
        self.card = card
        self.rawOCRText = rawOCRText
        self.originalImageData = originalImageData
        self.processedImageData = processedImageData
        self.ocrBlocks = ocrBlocks
        self.quad = quad
    }

    init(fields: ParsedContactFields, rawOCRText: String,
         originalImageData: Data?, processedImageData: Data?,
         ocrBlocks: [OCRTextBlock] = [], quad: CardQuad? = nil) {
        self.init(
            card: BusinessCard(fields: fields, rawOCRText: rawOCRText),
            rawOCRText: rawOCRText,
            originalImageData: originalImageData,
            processedImageData: processedImageData,
            ocrBlocks: ocrBlocks,
            quad: quad
        )
    }
}
