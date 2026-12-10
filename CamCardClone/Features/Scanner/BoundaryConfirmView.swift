import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// 边界确认页：在「选图 / 拍照」与「OCR」之间插入的一步。
///
/// 同时解决三份审核报告的三条意见（A-3、B #2、C F1/F2/F3）：
/// 显示原图与检测到的四边形、四角可拖动、提供「重新选择 / 确认」。
struct BoundaryConfirmView: View {
    let session: ScanSession
    let onConfirm: (CardQuad) -> Void
    let onReselect: () -> Void

    @State private var quad: CardQuad
    private let coordinateSpaceName = "boundary"

    init(session: ScanSession, onConfirm: @escaping (CardQuad) -> Void, onReselect: @escaping () -> Void) {
        self.session = session
        self.onConfirm = onConfirm
        self.onReselect = onReselect
        _quad = State(initialValue: session.quad)
    }

    var body: some View {
        VStack(spacing: 12) {
            VStack(spacing: 4) {
                Text("调整名片边界")
                    .font(.headline)
                Text(session.errorMessage ?? "拖动四角对准名片边缘，确认后自动校正并识别")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)

            GeometryReader { geometry in
                ZStack {
                    if let image = UIImage(data: session.originalData) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                        let rect = OCRImageOverlay.fittedRect(for: image.size, in: geometry.size)

                        Path { path in
                            let points = [
                                point(for: quad.topLeft, in: rect),
                                point(for: quad.topRight, in: rect),
                                point(for: quad.bottomRight, in: rect),
                                point(for: quad.bottomLeft, in: rect),
                            ]
                            path.addLines(points)
                            path.closeSubpath()
                        }
                        .stroke(Color.orange, lineWidth: 2)

                        handle(\.topLeft, in: rect, label: "topLeft")
                        handle(\.topRight, in: rect, label: "topRight")
                        handle(\.bottomRight, in: rect, label: "bottomRight")
                        handle(\.bottomLeft, in: rect, label: "bottomLeft")
                    } else {
                        Text("图片无法读取")
                            .foregroundStyle(.secondary)
                    }
                }
                .coordinateSpace(name: coordinateSpaceName)
            }
            .padding(.horizontal, 16)
            .accessibilityIdentifier("boundary-image")

            HStack(spacing: 12) {
                Button(role: .cancel) {
                    onReselect()
                } label: {
                    Label("重新选择", systemImage: "arrow.uturn.backward")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("scan-reselect")

                Button {
                    onConfirm(quad)
                } label: {
                    Label("确认", systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("scan-confirm-crop")
            }
            .padding(.horizontal, 24)
        }
        .padding(.vertical, 12)
    }

    private func point(for value: CGPointValue, in rect: CGRect) -> CGPoint {
        CGPoint(
            x: rect.minX + value.x * rect.width,
            y: rect.minY + (1 - value.y) * rect.height
        )
    }

    private func handle(
        _ corner: WritableKeyPath<CardQuad, CGPointValue>,
        in rect: CGRect,
        label: String
    ) -> some View {
        Circle()
            .fill(Color.white)
            .overlay(Circle().stroke(Color.orange, lineWidth: 3))
            .frame(width: 30, height: 30)
            .shadow(radius: 3)
            .position(point(for: quad[keyPath: corner], in: rect))
            .gesture(
                DragGesture(coordinateSpace: .named(coordinateSpaceName))
                    .onChanged { value in
                        guard rect.width > 0, rect.height > 0 else { return }
                        let x = (value.location.x - rect.minX) / rect.width
                        let y = 1 - (value.location.y - rect.minY) / rect.height
                        quad[keyPath: corner] = CGPointValue(
                            x: min(max(x, 0), 1),
                            y: min(max(y, 0), 1)
                        )
                    }
            )
            .accessibilityIdentifier("boundary-corner-\(label)")
    }
}
