import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// 结构化字段编辑界面：识别结果的人工校正入口（Human-in-the-Loop）。
struct CardEditView: View {
    @EnvironmentObject private var environment: AppEnvironment
    @Environment(\.dismiss) private var dismiss

    @State private var draft: CardDraft
    private let isNew: Bool
    private let onSaved: ((UUID) -> Void)?

    @State private var name: String
    @State private var company: String
    @State private var jobTitle: String
    @State private var department: String
    @State private var mobiles: String
    @State private var officePhones: String
    @State private var faxes: String
    @State private var emails: String
    @State private var websites: String
    @State private var address: String
    @State private var postalCode: String
    @State private var notes: String
    @State private var selectedTagIDs: Set<UUID>
    @State private var newTagName = ""
    @State private var showRawText = false

    init(draft: CardDraft, isNew: Bool, onSaved: ((UUID) -> Void)? = nil) {
        self._draft = State(initialValue: draft)
        self.isNew = isNew
        self.onSaved = onSaved
        let card = draft.card
        _name = State(initialValue: card.name ?? "")
        _company = State(initialValue: card.company ?? "")
        _jobTitle = State(initialValue: card.jobTitle ?? "")
        _department = State(initialValue: card.department ?? "")
        _mobiles = State(initialValue: card.mobiles.joined(separator: "\n"))
        _officePhones = State(initialValue: card.officePhones.joined(separator: "\n"))
        _faxes = State(initialValue: card.faxes.joined(separator: "\n"))
        _emails = State(initialValue: card.emails.joined(separator: "\n"))
        _websites = State(initialValue: card.websites.joined(separator: "\n"))
        _address = State(initialValue: card.address ?? "")
        _postalCode = State(initialValue: card.postalCode ?? "")
        _notes = State(initialValue: card.notes ?? "")
        _selectedTagIDs = State(initialValue: Set(card.tagIDs))
    }

    var body: some View {
        NavigationStack {
            Form {
                if let data = draft.originalImageData ?? draft.processedImageData,
                   let image = UIImage(data: data) {
                    Section("名片图像") {
                        OCRImageOverlay(image: image, blocks: draft.ocrBlocks)
                            .accessibilityIdentifier("edit-card-image")
                        if !draft.ocrBlocks.isEmpty {
                            Text("已高亮 \(draft.ocrBlocks.count) 处识别文字")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .accessibilityIdentifier("ocr-highlight-count")
                        }
                    }
                }

                if let raw = draft.rawOCRText, !raw.isEmpty {
                    // 折叠展示：卡面与字段优先出现在首屏，需要时再展开全文。
                    Section {
                        DisclosureGroup("识别原文", isExpanded: $showRawText) {
                            Text(raw)
                                .font(.footnote.monospaced())
                                .foregroundStyle(.secondary)
                                .accessibilityIdentifier("raw-ocr-text")
                        }
                    }
                }

                Section("基本信息") {
                    field("姓名", text: $name, id: "field-name")
                    field("公司", text: $company, id: "field-company")
                    field("职位", text: $jobTitle, id: "field-jobTitle")
                    field("部门", text: $department, id: "field-department")
                }

                Section("联系方式（每行一个）") {
                    multiline("手机", text: $mobiles, id: "field-mobiles")
                    multiline("办公电话", text: $officePhones, id: "field-officePhones")
                    multiline("传真", text: $faxes, id: "field-faxes")
                    multiline("邮箱", text: $emails, id: "field-emails")
                    multiline("网址", text: $websites, id: "field-websites")
                }

                Section("地址") {
                    field("地址", text: $address, id: "field-address")
                    field("邮编", text: $postalCode, id: "field-postalCode")
                }

                Section("备注") {
                    TextField("备注", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                        .accessibilityIdentifier("field-notes")
                }

                Section("标签") {
                    ForEach(environment.store.tags) { tag in
                        Button {
                            toggle(tag.id)
                        } label: {
                            HStack {
                                Text(tag.name).foregroundStyle(.primary)
                                Spacer()
                                if selectedTagIDs.contains(tag.id) {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                    HStack {
                        TextField("新建标签", text: $newTagName)
                            .accessibilityIdentifier("new-tag-field")
                        Button("添加") {
                            if let tag = environment.store.createTag(named: newTagName) {
                                selectedTagIDs.insert(tag.id)
                                newTagName = ""
                            }
                        }
                        .accessibilityIdentifier("add-tag-button")
                    }
                }
            }
            .navigationTitle(isNew ? "确认名片" : "编辑名片")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .accessibilityIdentifier("edit-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .accessibilityIdentifier("edit-save")
                        .disabled(!hasAnyContent)
                }
            }
        }
    }

    /// 空名片没有保存意义（T20：字段为空时的异常路径）。
    private var hasAnyContent: Bool {
        [name, company, jobTitle, department, address, postalCode, notes,
         mobiles, officePhones, faxes, emails, websites]
            .contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private func field(_ title: String, text: Binding<String>, id: String) -> some View {
        // 不用 LabeledContent：iOS 16 上它会把子元素合并成一个无障碍元素，
        // 导致 UI 测试无法按标识符定位输入框。HStack 布局与原生 LabeledContent 视觉一致。
        HStack(alignment: .firstTextBaseline) {
            Text(title).foregroundStyle(.secondary)
            Spacer(minLength: 12)
            TextField(title, text: text)
                .multilineTextAlignment(.trailing)
                .accessibilityIdentifier(id)
        }
    }

    private func multiline(_ title: String, text: Binding<String>, id: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            TextField(title, text: text, axis: .vertical)
                .lineLimit(1...4)
                .accessibilityIdentifier(id)
        }
    }

    private func toggle(_ tagID: UUID) {
        if selectedTagIDs.contains(tagID) {
            selectedTagIDs.remove(tagID)
        } else {
            selectedTagIDs.insert(tagID)
        }
    }

    private func lines(_ text: String) -> [String] {
        text.split(separator: "\n")
            .flatMap { $0.split(separator: ",") }
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    private func save() {
        var card = draft.card
        card.name = TextNormalizer.sanitized(name)
        card.company = TextNormalizer.sanitized(company)
        card.jobTitle = TextNormalizer.sanitized(jobTitle)
        card.department = TextNormalizer.sanitized(department)
        card.mobiles = lines(mobiles)
        card.officePhones = lines(officePhones)
        card.faxes = lines(faxes)
        card.emails = lines(emails)
        card.websites = lines(websites)
        card.address = TextNormalizer.sanitized(address)
        card.postalCode = TextNormalizer.sanitized(postalCode)
        card.notes = TextNormalizer.sanitized(notes)
        card.tagIDs = Array(selectedTagIDs)

        if let original = draft.originalImageData, let processed = draft.processedImageData {
            if let paths = try? environment.store.saveImages(original: original, processed: processed, cardID: card.id) {
                card.originalImagePath = paths.original
                card.processedImagePath = paths.processed
            }
        }
        if let raw = draft.rawOCRText { card.rawOCRText = raw }
        if let quad = draft.quad { card.quad = quad }

        if isNew {
            environment.store.add(card)
        } else {
            environment.store.update(card)
        }
        onSaved?(card.id)
        dismiss()
    }
}

/// 卡面 + OCR 文本块高亮。
///
/// Vision 的 `boundingBox` 是左下原点的归一化坐标；这里按 `scaledToFit` 计算实际绘制矩形，
/// 再翻转 y 轴，保证不同图片宽高比下高亮框都与文字对齐。
struct OCRImageOverlay: View {
    let image: UIImage
    let blocks: [OCRTextBlock]

    var body: some View {
        GeometryReader { geometry in
            let rect = Self.fittedRect(for: image.size, in: geometry.size)
            ZStack(alignment: .topLeading) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: geometry.size.width, height: geometry.size.height)

                ForEach(Array(blocks.enumerated()), id: \.offset) { index, block in
                    if let box = block.boundingBox {
                        Rectangle()
                            .fill(Color.orange.opacity(0.22))
                            .overlay(Rectangle().stroke(Color.orange, lineWidth: 1))
                            .frame(width: box.width * rect.width, height: box.height * rect.height)
                            .position(
                                x: rect.minX + box.midX * rect.width,
                                y: rect.minY + (1 - box.midY) * rect.height
                            )
                            .accessibilityElement()
                            .accessibilityIdentifier("ocr-highlight-\(index)")
                    }
                }
            }
        }
        .frame(height: 180)
        .clipped()
    }

    /// 与 `Image.scaledToFit` 等价的绘制矩形（居中留白）。
    static func fittedRect(for imageSize: CGSize, in container: CGSize) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0,
              container.width > 0, container.height > 0 else { return .zero }
        let scale = min(container.width / imageSize.width, container.height / imageSize.height)
        let size = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        return CGRect(
            x: (container.width - size.width) / 2,
            y: (container.height - size.height) / 2,
            width: size.width,
            height: size.height
        )
    }
}
