import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var env: AppEnvironment

    @State private var draft: DailyEntry?
    @State private var advice: Advice?
    @State private var usedModel = false
    @State private var adviceRestored = false
    @State private var isGenerating = false
    @State private var showHistory = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 18) {
                        header
                        if let draft {
                            metricsCard(draft: draft)
                        }
                        generateButton
                        if let advice {
                            AdviceCardView(advice: advice, badge: badgeText) {
                                complete(advice)
                            } onSpeak: {
                                env.speech.speak(advice.spokenText)
                            } onStop: {
                                env.speech.stop()
                            }
                            .id("advice-card")
                        } else {
                            coachPlaceholder
                        }
                        if env.developerMode {
                            developerDayBar
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 110)
                }
                .onChange(of: advice?.id) { _, newValue in
                    guard newValue != nil else { return }
                    withAnimation(.easeInOut(duration: 0.35)) {
                        proxy.scrollTo("advice-card", anchor: .center)
                    }
                }
            }
            .background(background.ignoresSafeArea())
            .navigationTitle("今日")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Text(env.modelAvailable ? "端侧 AI" : "规则模式")
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(env.modelAvailable ? Theme.mint.opacity(0.2) : Color.gray.opacity(0.25)))
                        .foregroundStyle(env.modelAvailable ? Theme.mint : .secondary)
                }
            }
            .task {
                loadDraft()
                await env.refreshWeather()
            }
            .onChange(of: env.store.activePersonaID) { _, _ in
                loadDraft()
                advice = nil
                env.speech.stop()
            }
            .onChange(of: env.dayOffset) { _, _ in
                loadDraft()
                advice = nil
                env.speech.stop()
            }
            .sheet(isPresented: $showHistory) {
                HistoryView()
            }
        }
    }

    private var background: some View {
        LinearGradient(
            colors: [Color(red: 0.03, green: 0.07, blue: 0.10), Color(red: 0.06, green: 0.14, blue: 0.15)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - 头部

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(greeting)
                    .font(.title2.weight(.bold))
                Spacer()
                if streak > 0 {
                    Button {
                        showHistory = true
                    } label: {
                        Label("\(streak) 天", systemImage: "flame.fill")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Theme.amber.opacity(0.18)))
                            .foregroundStyle(Theme.amber)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("streak-badge")
                    .accessibilityHint("查看往日记录")
                }
            }
            Text(env.currentDay.formatted(.dateTime.month().day().weekday(.wide).locale(Locale(identifier: "zh_CN"))))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let weather = env.weather {
                HStack(spacing: 12) {
                    Label(String(format: "%.0f°C", weather.temperature), systemImage: "thermometer.medium")
                    if let aqi = weather.aqi {
                        Label("AQI \(aqi)", systemImage: "aqi.medium")
                    }
                    Text(weather.isLive ? "实时" : "离线数据")
                        .foregroundStyle(.tertiary)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("weather-row")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var badgeText: String {
        if adviceRestored { return "当日建议 · 已记录" }
        return usedModel ? "AI 置信度 \(Int((advice?.confidence ?? 0) * 100))%" : "规则回退"
    }

    private var streak: Int {
        HealthMetrics.streak(entries: env.store.entries, today: env.currentDay)
    }

    private var dayTitle: String {
        env.dayOffset == 0 ? "今天" : "历史日期"
    }

    private var developerDayBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Button {
                    env.shiftDay(by: -1)
                } label: {
                    Label("前一天", systemImage: "chevron.left")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("day-back")

                Text(env.currentDay.formatted(.dateTime.month().day().locale(Locale(identifier: "zh_CN"))))
                    .font(.subheadline.weight(.semibold))
                    .frame(minWidth: 72)

                Button {
                    env.shiftDay(by: 1)
                } label: {
                    Label("后一天", systemImage: "chevron.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(env.dayOffset >= 0)
                .accessibilityIdentifier("day-forward")
            }
            if env.dayOffset != 0 {
                Button("回到今天") { env.resetDay() }
                    .font(.caption)
                    .accessibilityIdentifier("day-reset")
            }
            Text("开发者模式：仅用于测试时间相关功能，数据按所选日期读写。")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.04)))
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<11: return "早上好，先看一眼今天"
        case 11..<18: return "下午好，今天状态如何"
        default: return "晚上好，今天辛苦了"
        }
    }

    // MARK: - 快照

    private func metricsCard(draft: DailyEntry) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("30 秒快照")
                    .font(.headline)
                Spacer()
                Text("\(dayTitle) · \(env.currentDay.formatted(.dateTime.month().day().locale(Locale(identifier: "zh_CN"))))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            sliderRow(title: "睡眠", value: String(format: "%.1f 小时", draft.sleepHours), icon: "bed.double.fill", tint: Theme.sky) {
                Slider(value: binding(\.sleepHours), in: 3...11, step: 0.5)
            }
            sliderRow(title: "久坐", value: String(format: "%.1f 小时", draft.sedentaryHours), icon: "chair.lounge.fill", tint: Theme.amber) {
                Slider(value: binding(\.sedentaryHours), in: 0...14, step: 0.5)
            }
            sliderRow(title: "饮水", value: String(format: "%.0f 杯", draft.waterCups), icon: "drop.fill", tint: Theme.mint) {
                Slider(value: binding(\.waterCups), in: 0...12, step: 0.5)
            }
            sliderRow(title: "步数", value: "\(draft.steps)", icon: "figure.walk", tint: Theme.mint) {
                Slider(value: stepsBinding, in: 0...20000, step: 500)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("心情", systemImage: "face.smiling")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(moodWord(draft.mood))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.amber)
                }
                HStack(spacing: 10) {
                    ForEach(1...5, id: \.self) { score in
                        Button {
                            update { $0.mood = score }
                        } label: {
                            Text(moodEmoji(score))
                                .font(.title2)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(draft.mood == score ? Theme.amber.opacity(0.22) : Color.white.opacity(0.04))
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("mood-\(score)")
                    }
                }
            }

            Toggle(isOn: binding(\.lateNight)) {
                Label("昨晚 0 点后才睡", systemImage: "moon.stars.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .tint(Theme.rose)
        }
        .card()
    }

    private func sliderRow<Content: View>(title: String, value: String, icon: String, tint: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(title, systemImage: icon)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
            }
            content()
                .tint(tint)
        }
    }

    private var stepsBinding: Binding<Double> {
        Binding(
            get: { Double(draft?.steps ?? 0) },
            set: { newValue in update { $0.steps = Int(newValue) } }
        )
    }

    private func binding<T>(_ keyPath: WritableKeyPath<DailyEntry, T>) -> Binding<T> {
        Binding(
            get: { draft![keyPath: keyPath] },
            set: { newValue in update { $0[keyPath: keyPath] = newValue } }
        )
    }

    private func update(_ change: (inout DailyEntry) -> Void) {
        guard var current = draft else { return }
        change(&current)
        draft = current
    }

    // MARK: - 生成

    private var generateButton: some View {
        Button {
            generate()
        } label: {
            HStack {
                if isGenerating {
                    ProgressView().tint(.black)
                } else {
                    Image(systemName: "sparkles")
                }
                Text(advice == nil ? "生成今日建议" : "换一条建议")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.mint, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .foregroundStyle(.black)
        }
        .disabled(isGenerating)
        .accessibilityIdentifier("generate-advice")
    }

    private var coachPlaceholder: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("AI 教练在等你的今天")
                .font(.headline)
            Text("填好上面的快照，点「生成今日建议」。教练会挑出一件今天最值得做的事，而不是给你一份 20 条的清单。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func generate() {
        guard var current = draft else { return }
        current.adviceFocus = nil
        env.store.upsert(current)
        draft = current
        isGenerating = true
        Task {
            let (result, usedModel) = await env.makeAdvice(entries: env.store.entries, today: env.currentDay)
            var entry = current
            entry.adviceFocus = result.focus.rawValue
            env.store.upsert(entry)
            draft = env.store.entry(on: env.currentDay)
            advice = result
            adviceRestored = false
            self.usedModel = usedModel
            isGenerating = false
        }
    }

    private func complete(_ advice: Advice) {
        guard var entry = env.store.entry(on: env.currentDay) else { return }
        // 取消打卡只在开发者模式下开放，避免演示时误触
        if entry.adviceCompleted && !env.developerMode { return }
        let wasCompleted = entry.adviceCompleted
        entry.adviceCompleted.toggle()
        env.store.upsert(entry)
        draft = entry
        // 只处理「待完成 → 完成」这一次跳变；取消完成不弹。
        if !wasCompleted && entry.adviceCompleted {
            env.celebrateCompletion()
        }
    }

    private func loadDraft() {
        let entry = env.store.entry(on: env.currentDay)
        draft = entry ?? DailyEntry(day: env.currentDay)
        // 往日记录默认已经生成过建议：切换日期时直接还原，不需要再点生成。
        if let entry, let raw = entry.adviceFocus, let focus = Advice.Focus(rawValue: raw) {
            advice = AdviceEngine.make(
                focus: focus,
                confidence: 0,
                entries: env.store.entries,
                today: env.currentDay,
                weather: env.weather
            )
            adviceRestored = true
            usedModel = false
        } else {
            advice = nil
            adviceRestored = false
        }
    }

    private func moodWord(_ score: Int) -> String {
        ["", "很差", "偏低", "一般", "不错", "很好"][max(1, min(5, score))]
    }

    private func moodEmoji(_ score: Int) -> String {
        ["", "😞", "😕", "😐", "🙂", "😄"][max(1, min(5, score))]
    }
}
