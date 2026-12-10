import SwiftUI

struct AdviceCardView: View {
    @EnvironmentObject private var env: AppEnvironment

    let advice: Advice
    let usedModel: Bool
    var onComplete: () -> Void
    var onSpeak: () -> Void
    var onStop: () -> Void

    private var tint: Color { Theme.color(for: advice.focus) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: Theme.icon(for: advice.focus))
                    .font(.title3)
                    .foregroundStyle(tint)
                Text("今日重点 · \(Theme.name(for: advice.focus))")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tint)
                Spacer()
                Text(usedModel ? "AI 置信度 \(Int(advice.confidence * 100))%" : "规则回退")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Text(advice.title)
                .font(.title3.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("advice-title")

            Text(advice.why)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("advice-why")

            Divider().overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 10) {
                Text("今天做这三件")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                ForEach(Array(advice.actions.enumerated()), id: \.offset) { index, action in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(index + 1)")
                            .font(.caption2.weight(.bold))
                            .frame(width: 20, height: 20)
                            .background(Circle().fill(tint.opacity(0.2)))
                            .foregroundStyle(tint)
                        Text(action)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            HStack(spacing: 10) {
                Button {
                    env.speech.isSpeaking ? onStop() : onSpeak()
                } label: {
                    Label(env.speech.isSpeaking ? "停止播报" : "听教练说", systemImage: env.speech.isSpeaking ? "stop.fill" : "speaker.wave.2.fill")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("speak-advice")

                Button(action: onComplete) {
                    Label(completeButtonTitle, systemImage: completedToday ? "checkmark.circle.fill" : "checkmark.circle")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 12).fill(tint.opacity(completedToday ? 0.9 : 0.25)))
                        .foregroundStyle(completedToday ? .black : tint)
                }
                .buttonStyle(.plain)
                .disabled(completedToday && !env.developerMode)
                .accessibilityIdentifier("complete-advice")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.card)
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(tint)
                        .frame(width: 4)
                        .padding(.vertical, 16)
                }
        )
    }

    private var completedToday: Bool {
        env.store.entry(on: env.currentDay)?.adviceCompleted ?? false
    }

    private var completeButtonTitle: String {
        if !completedToday { return "我完成了" }
        return env.developerMode ? "取消打卡" : "已完成"
    }
}
