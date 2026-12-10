import SwiftUI
#if canImport(UIKit)
import AVFoundation
import Photos
import PhotosUI
import UIKit
#endif

/// 识别进度状态机：检测边界 → 人工确认 → 校正 → OCR → 字段解析 → 人工确认。
struct ScanSession: Identifiable {
    let id = UUID()
    var originalData: Data
    var processedData: Data?
    var quad: CardQuad = .wholeImage
    var rawText: String?
    var ocrBlocks: [OCRTextBlock] = []
    var fields: ParsedContactFields?
    var errorMessage: String?
    var stage: Stage = .detecting

    enum Stage: Equatable {
        case detecting
        case adjustingBoundary
        case correcting
        case recognizing
        case ready
        case failed
    }
}

struct ScannerView: View {
    @EnvironmentObject private var environment: AppEnvironment
    @Environment(\.dismiss) private var dismiss

    /// 保存成功回调：把新名片 ID 交给调用方（名片夹负责关闭扫描 sheet 并进入详情）。
    var onSaved: ((UUID) -> Void)? = nil

    @State private var pickerSheet: PickerSheet?
    @State private var session: ScanSession?
    @State private var savedCardID: UUID?
    /// 用 item 驱动的 sheet：草稿随展示值一起传入，避免「先改 session 再设 bool」
    /// 时 sheet 内容还是上一帧的 nil，导致表单被立即关闭。
    @State private var editPresentation: EditPresentation?

    struct EditPresentation: Identifiable {
        let id = UUID()
        let draft: CardDraft
    }

    private enum PickerSheet: String, Identifiable {
        case camera
        case photoLibrary

        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            Group {
                if let session, session.stage == .adjustingBoundary {
                    BoundaryConfirmView(
                        session: session,
                        onConfirm: confirmBoundary,
                        onReselect: { self.session = nil }
                    )
                } else {
                    choiceView
                }
            }
            .navigationTitle("扫描名片")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .accessibilityIdentifier("scanner-cancel")
                }
            }
            .overlay {
                if let session, session.stage != .adjustingBoundary, session.stage != .ready {
                    recognitionOverlay(session)
                }
            }
            .task {
                #if DEBUG
                // UI 测试：跳过相机，直接用打包内的合成名片图像走完整识别链路（T06 / T19）。
                if AppEnvironment.pendingInjectedScan,
                   let id = LaunchOptions.injectedScanFixtureID,
                   let data = Fixtures.imageData(id: id, variant: LaunchOptions.injectedScanVariant) {
                    startDetection(with: data)
                }
                AppEnvironment.consumeInjectedScan()
                #endif
            }
            .sheet(item: $editPresentation, onDismiss: handleEditDismiss) { presentation in
                CardEditView(
                    draft: presentation.draft,
                    isNew: true,
                    onSaved: { savedCardID = $0 }
                )
            }
        }
    }

    private var choiceView: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("拍摄或导入一张名片")
                .font(.headline)
            switch cameraState {
            case .denied:
                // T03：权限被拒绝时给出明确说明与替代入口，不静默失败。
                Text("相机权限已被拒绝，可在系统设置中开启，或从照片库导入名片。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("camera-permission-denied")
                Button {
                    openSettings()
                } label: {
                    Label("前往设置", systemImage: "gearshape")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("scanner-open-settings")
            case .unavailable:
                Text("当前设备没有可用相机，请从照片库导入名片。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("camera-unavailable")
            case .ready:
                Button {
                    pickerSheet = .camera
                } label: {
                    Label("拍照", systemImage: "camera")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("scanner-camera")
            }

            Button {
                pickerSheet = .photoLibrary
            } label: {
                Label("从照片库导入", systemImage: "photo.on.rectangle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("scanner-library")
        }
        .padding(32)
        // 系统控制器必须模态弹出（sheet / fullScreenCover），不能作为子视图嵌进
        // SwiftUI 层级，否则照片选择器在 iOS 26/27 上是空白页（审核报告 B #1）。
        .fullScreenCover(item: $pickerSheet) { sheet in
            switch sheet {
            case .camera:
                CameraPicker(source: .camera) { data in
                    pickerSheet = nil
                    if let data { startDetection(with: data) }
                } onCancel: {
                    pickerSheet = nil
                }
            case .photoLibrary:
                PhotoPicker { data in
                    pickerSheet = nil
                    if let data { startDetection(with: data) }
                } onCancel: {
                    pickerSheet = nil
                }
            }
        }
    }

    private enum CameraState {
        case ready, denied, unavailable
    }

    private var cameraState: CameraState {
        #if canImport(UIKit)
        switch LaunchOptions.cameraAuthorizationOverride {
        case "denied": return .denied
        case "authorized": return .ready
        default: break
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied, .restricted:
            return .denied
        default:
            return UIImagePickerController.isSourceTypeAvailable(.camera) ? .ready : .unavailable
        }
        #else
        return .unavailable
        #endif
    }

    private func openSettings() {
        #if canImport(UIKit)
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
        #endif
    }

    private func recognitionOverlay(_ session: ScanSession) -> some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 16) {
                switch session.stage {
                case .detecting:
                    ProgressView().controlSize(.large)
                    Text("正在检测名片边缘…")
                        .accessibilityIdentifier("scan-stage-detecting")
                case .correcting:
                    ProgressView().controlSize(.large)
                    Text("正在校正名片区域…")
                        .accessibilityIdentifier("scan-stage-correcting")
                case .recognizing:
                    ProgressView().controlSize(.large)
                    Text("正在识别文字…")
                        .accessibilityIdentifier("scan-stage-recognizing")
                case .failed:
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                    Text(session.errorMessage ?? "识别失败")
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier("scan-error")
                    HStack {
                        Button("重试") { confirmBoundary(session.quad) }
                        Button("手动录入") {
                            sessionErrorToManual(session)
                        }
                        .accessibilityIdentifier("scan-manual-fallback")
                    }
                case .adjustingBoundary, .ready:
                    EmptyView()
                }
            }
            .padding(28)
            .background(RoundedRectangle(cornerRadius: 16).fill(.background))
            .padding(40)
        }
    }

    /// 第一步：只检测边界，进入边界确认页（自动检测失败时四边形为整图）。
    private func startDetection(with data: Data) {
        var current = ScanSession(originalData: data)
        current.stage = .detecting
        session = current
        Task {
            do {
                let detected = try CardImageCorrector.detect(data)
                current.originalData = detected.originalData
                current.quad = detected.quad
                current.stage = .adjustingBoundary
                session = current
            } catch {
                current.stage = .failed
                current.errorMessage = error.localizedDescription
                session = current
            }
        }
    }

    /// 第二步：用户确认四角后校正并 OCR。
    private func confirmBoundary(_ quad: CardQuad) {
        guard var current = session else { return }
        current.quad = quad
        current.stage = .correcting
        session = current
        let extractor = environment.textExtractor
        Task {
            do {
                let corrected = try CardImageCorrector.correct(current.originalData, quad: quad)
                current.processedData = corrected.data
                current.stage = .recognizing
                session = current

                let result = try await extractor.extract(from: corrected.data)
                current.rawText = result.rawText
                current.ocrBlocks = result.blocks
                current.fields = BusinessCardFieldParser().parse(result.rawText)
                current.stage = .ready
                session = current
                editPresentation = EditPresentation(
                    draft: CardDraft(
                        fields: current.fields ?? ParsedContactFields(),
                        rawOCRText: current.rawText ?? "",
                        originalImageData: current.originalData,
                        processedImageData: current.processedData ?? current.originalData,
                        ocrBlocks: current.ocrBlocks,
                        quad: current.quad
                    )
                )
            } catch {
                current.stage = .failed
                current.errorMessage = error.localizedDescription
                session = current
            }
        }
    }

    /// 确认表单关闭：保存 → 把新 ID 交给调用方；取消 → 结束扫描流程（T20）。
    private func handleEditDismiss() {
        let saved = savedCardID
        savedCardID = nil
        session = nil
        if let saved, let onSaved {
            onSaved(saved)
        } else {
            dismiss()
        }
    }

    private func sessionErrorToManual(_ session: ScanSession) {
        let draft = CardDraft(
            fields: ParsedContactFields(),
            rawOCRText: session.rawText ?? "",
            originalImageData: session.originalData,
            processedImageData: session.processedData,
            ocrBlocks: session.ocrBlocks,
            quad: session.quad
        )
        self.session = nil
        editPresentation = EditPresentation(draft: draft)
    }
}

#if canImport(UIKit)
struct CameraPicker: UIViewControllerRepresentable {
    let source: UIImagePickerController.SourceType
    let onImage: (Data?) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = source
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onImage: onImage, onCancel: onCancel)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let onImage: (Data?) -> Void
        private let onCancel: () -> Void

        init(onImage: @escaping (Data?) -> Void, onCancel: @escaping () -> Void) {
            self.onImage = onImage
            self.onCancel = onCancel
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            let image = info[.originalImage] as? UIImage
            onImage(image?.normalizedUp().jpegData(compressionQuality: 0.9))
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCancel()
        }
    }
}

/// 照片库选择器：PHPicker 不需要相册权限，且必须模态弹出（审核报告 B #1）。
struct PhotoPicker: UIViewControllerRepresentable {
    let onImage: (Data?) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .images
        configuration.selectionLimit = 1
        configuration.preferredAssetRepresentationMode = .current
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onImage: onImage, onCancel: onCancel)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        private let onImage: (Data?) -> Void
        private let onCancel: () -> Void

        init(onImage: @escaping (Data?) -> Void, onCancel: @escaping () -> Void) {
            self.onImage = onImage
            self.onCancel = onCancel
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else {
                onCancel()
                return
            }
            provider.loadObject(ofClass: UIImage.self) { object, _ in
                let image = object as? UIImage
                let data = image?.normalizedUp().jpegData(compressionQuality: 0.9)
                DispatchQueue.main.async {
                    self.onImage(data)
                }
            }
        }
    }
}
#endif
