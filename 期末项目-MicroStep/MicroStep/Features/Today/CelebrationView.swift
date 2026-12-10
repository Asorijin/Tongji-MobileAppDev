import SwiftUI

/// 完成打卡后的反馈：只在「待完成 → 完成」那一刻立即出现，不播放动画、不放纸屑。
struct CelebrationView: View {
    var title: String = "恭喜完成今日任务"
    var subtitle: String = "连续打卡又多了 1 天"
    var onDismiss: () -> Void = {}

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()

            VStack(spacing: 10) {
                Text("🎉")
                    .font(.system(size: 52))
                Text(title)
                    .font(.title3.weight(.bold))
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 24)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Theme.card))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Theme.mint.opacity(0.35), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.55), radius: 30, y: 14)
            .accessibilityIdentifier("celebration-card")
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onDismiss)
    }
}
