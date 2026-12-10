import Charts
import Photos
import SwiftUI

struct WeeklyView: View {
    @EnvironmentObject private var env: AppEnvironment

    @State private var poster: UIImage?
    @State private var isRendering = false
    @State private var saveMessage: String?
    @State private var showPreview = false

    /// 7 天窗口（含今天），跟随开发者模式的当前日期。
    private var points: [WeekPoint] {
        let calendar = Calendar.current
        return (0..<7).compactMap { index in
            guard let day = calendar.date(byAdding: .day, value: index - 6, to: env.currentDay) else { return nil }
            let entry = env.store.entry(on: day)
            let completed = entry?.adviceCompleted ?? false
            return WeekPoint(
                day: day,
                sleepHours: completed ? (entry?.sleepHours ?? 0) : 0,
                steps: completed ? (entry?.steps ?? 0) : 0,
                completed: completed
            )
        }
    }

    /// 只统计已完成的那些天；没打卡的天不计入分母。
    private var completedEntries: [DailyEntry] {
        points.compactMap { point in
            guard point.completed, let entry = env.store.entry(on: point.day) else { return nil }
            return entry
        }
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 18) {
                        summaryCard
                        radarCard
                        sleepChartCard
                        stepChartCard
                        insightCard
                        posterCard
                            .id("poster-card")
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 110)
                }
                .onChange(of: poster != nil) { _, hasPoster in
                    guard hasPoster else { return }
                    withAnimation(.easeInOut(duration: 0.35)) {
                        proxy.scrollTo("poster-card", anchor: .bottom)
                    }
                }
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("周报")
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(isPresented: $showPreview) {
                if let poster {
                    PosterPreviewView(image: poster) { showPreview = false }
                }
            }
            .alert("已保存到相册", isPresented: Binding(
                get: { saveMessage != nil },
                set: { if !$0 { saveMessage = nil } }
            )) {
                Button("好", role: .cancel) { saveMessage = nil }
            } message: {
                Text(saveMessage ?? "")
            }
        }
    }

    // MARK: - 概览

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                statTile("平均睡眠", String(format: "%.1f", averageSleep), "小时")
                statTile("日均步数", "\(averageSteps)", "步")
                statTile("完成建议", "\(completedCount)", "次")
            }
            if completedEntries.count < 7 {
                Text("本周有 \(7 - completedEntries.count) 天未打卡，平均值按已完成的 \(completedEntries.count) 天计算")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func statTile(_ title: String, _ value: String, _ unit: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value).font(.title3.weight(.bold))
                Text(unit).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
    }

    // MARK: - 雷达

    private var radarCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("五维状态")
                .font(.headline)
            Text("越靠外越好；久坐越长，作息分越低")
                .font(.caption)
                .foregroundStyle(.secondary)
            RadarChartView(axes: HealthMetrics.radar(entries: completedEntries, today: env.currentDay))
                .frame(height: 280)
        }
        .card()
    }

    // MARK: - 图表

    private var sleepChartCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("最近 7 天睡眠").font(.headline)
            Chart(points) { point in
                BarMark(
                    x: .value("日期", point.day, unit: .day),
                    y: .value("睡眠", point.sleepHours)
                )
                .foregroundStyle(Theme.sky.gradient)
                .cornerRadius(5)
            }
            .chartYScale(domain: 0...10)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { value in
                    AxisValueLabel(format: .dateTime.weekday(.narrow).locale(Locale(identifier: "zh_CN")), centered: true)
                }
            }
            .frame(height: 150)
        }
        .card()
    }

    private var stepChartCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("最近 7 天步数").font(.headline)
            Chart(points) { point in
                LineMark(
                    x: .value("日期", point.day, unit: .day),
                    y: .value("步数", point.steps)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(Theme.mint)
                AreaMark(
                    x: .value("日期", point.day, unit: .day),
                    y: .value("步数", point.steps)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(LinearGradient(colors: [Theme.mint.opacity(0.4), .clear], startPoint: .top, endPoint: .bottom))
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { value in
                    AxisValueLabel(format: .dateTime.weekday(.narrow).locale(Locale(identifier: "zh_CN")), centered: true)
                }
            }
            .frame(height: 140)
        }
        .card()
    }

    // MARK: - 解读

    private var insightCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("AI 解读", systemImage: "text.bubble.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.mint)
            Text(HealthMetrics.weeklyInsight(entries: completedEntries, today: env.currentDay))
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    // MARK: - 海报

    private var posterCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("周报海报").font(.headline)
            Text(poster == nil ? "用本机图像管线合成，不经过任何服务器。" : "点图片可放大查看；数据变化后可重新生成。")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let poster {
                Button {
                    showPreview = true
                } label: {
                    Image(uiImage: poster)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 150)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.caption2.weight(.bold))
                                .padding(6)
                                .background(Circle().fill(.black.opacity(0.55)))
                                .foregroundStyle(.white)
                                .padding(8)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("poster-thumbnail")

                HStack(spacing: 8) {
                    ShareLink(item: Image(uiImage: poster), preview: SharePreview("我的微步周报", image: Image(uiImage: poster))) {
                        Label("分享", systemImage: "square.and.arrow.up")
                            .font(.footnote.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.mint.opacity(0.2)))
                    }
                    .accessibilityIdentifier("share-poster")

                    Button {
                        saveToPhotos(poster)
                    } label: {
                        Label("存相册", systemImage: "photo.badge.arrow.down")
                            .font(.footnote.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("save-poster")

                    Button {
                        renderPoster()
                    } label: {
                        Label(isRendering ? "合成中" : "重新生成", systemImage: "arrow.triangle.2.circlepath")
                            .font(.footnote.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                    .disabled(isRendering)
                    .accessibilityIdentifier("regenerate-poster")
                }
            } else {
                Button {
                    renderPoster()
                } label: {
                    HStack {
                        if isRendering { ProgressView().tint(.black) } else { Image(systemName: "wand.and.stars") }
                        Text(isRendering ? "正在合成…" : "生成海报")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Theme.mint))
                    .foregroundStyle(.black)
                }
                .disabled(isRendering)
                .accessibilityIdentifier("make-poster")
            }
        }
        .card()
    }

    // MARK: - 计算

    private var averageSleep: Double {
        HealthMetrics.average(completedEntries.map(\.sleepHours))
    }

    private var averageSteps: Int {
        guard !completedEntries.isEmpty else { return 0 }
        return completedEntries.reduce(0) { $0 + $1.steps } / completedEntries.count
    }

    private var completedCount: Int {
        completedEntries.filter(\.adviceCompleted).count
    }

    private func renderPoster() {
        isRendering = true
        let personaName = env.store.activePersona?.name ?? "我的健康周报"
        let sleep = averageSleep
        let steps = averageSteps
        let completed = completedCount
        let streak = HealthMetrics.streak(entries: env.store.entries, today: env.currentDay)
        let insight = HealthMetrics.weeklyInsight(entries: completedEntries, today: env.currentDay)
        let range: String = {
            guard let first = points.first?.day, let last = points.last?.day else { return "" }
            let formatter = DateFormatter()
            formatter.dateFormat = "M月d日"
            return "\(formatter.string(from: first)) – \(formatter.string(from: last))"
        }()

        Task.detached(priority: .userInitiated) {
            let image = PosterRenderer.make(
                personaName: personaName,
                dateRange: range,
                insight: insight,
                streak: streak,
                averageSleep: sleep,
                averageSteps: steps,
                completedCount: completed
            )
            await MainActor.run {
                poster = image
                isRendering = false
            }
        }
    }

    private func saveToPhotos(_ image: UIImage) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in saveMessage = "没有相册写入权限，请到设置里开启。" }
                return
            }
            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            Task { @MainActor in saveMessage = "海报已保存，可以在「照片」里找到。" }
        }
    }
}

private struct WeekPoint: Identifiable {
    let day: Date
    let sleepHours: Double
    let steps: Int
    let completed: Bool
    var id: Date { day }
}
