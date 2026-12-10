import Foundation

/// 纯计算层：所有派生指标都在这里，便于单元测试，不依赖 UI 与存储。
enum HealthMetrics {
    static let modelFeatureNames = [
        "近 7 日平均睡眠", "今日久坐时长", "今日饮水", "今日心情", "今日步数", "近 7 日熬夜次数", "连续打卡天数",
    ]

    static func clamp(_ value: Double, _ range: ClosedRange<Double> = 0...1) -> Double {
        min(max(value, range.lowerBound), range.upperBound)
    }

    /// 连续打卡天数：只统计标记为“已完成”的连续天数。
    /// 今天未完成时从昨天开始数（不把日常待完成当成断签）；
    /// 任何一天取消完成，链条就在那一天断开。
    static func streak(entries: [DailyEntry], today: Date = Date(), calendar: Calendar = .current) -> Int {
        let byDay = Dictionary(
            entries.map { (calendar.startOfDay(for: $0.day), $0) },
            uniquingKeysWith: { first, _ in first }
        )
        var cursor = calendar.startOfDay(for: today)
        if byDay[cursor]?.adviceCompleted != true {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor) else { return 0 }
            cursor = yesterday
        }
        var count = 0
        while let entry = byDay[cursor], entry.adviceCompleted {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    /// 最近 7 天（含今天），按日期升序；缺的日子不补。
    static func recent(_ entries: [DailyEntry], days: Int = 7, endingAt date: Date = Date(), calendar: Calendar = .current) -> [DailyEntry] {
        let end = calendar.startOfDay(for: date)
        guard let start = calendar.date(byAdding: .day, value: -(days - 1), to: end) else { return [] }
        return entries
            .filter { $0.day >= start && $0.day <= end }
            .sorted { $0.day < $1.day }
    }

    static func average(_ values: [Double]) -> Double {
        values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)
    }

    /// 雷达图五维（0...1）。久坐取反向：越久越低。
    struct RadarAxis: Identifiable, Equatable {
        var id: String { name }
        var name: String
        var value: Double
    }

    static func radar(entries: [DailyEntry], today: Date = Date()) -> [RadarAxis] {
        let recent = recent(entries, endingAt: today)
        guard !recent.isEmpty else {
            return ["睡眠", "活动", "补水", "心情", "作息"].map { RadarAxis(name: $0, value: 0) }
        }
        let sleep = average(recent.map(\.sleepHours))
        let steps = average(recent.map { Double($0.steps) })
        let water = average(recent.map(\.waterCups))
        let mood = average(recent.map { Double($0.mood) })
        let sedentary = average(recent.map(\.sedentaryHours))
        return [
            RadarAxis(name: "睡眠", value: clamp(sleep / 8)),
            RadarAxis(name: "活动", value: clamp(steps / 10_000)),
            RadarAxis(name: "补水", value: clamp(water / 8)),
            RadarAxis(name: "心情", value: clamp(mood / 5)),
            RadarAxis(name: "作息", value: clamp(1 - sedentary / 10)),
        ]
    }

    /// 喂给 CoreML 模型的 7 个特征。顺序与训练脚本 `Tools/train_advice_model.py` 严格一致。
    static func modelFeatures(entries: [DailyEntry], today: Date = Date()) -> [Double] {
        let recent = recent(entries, endingAt: today)
        let todayEntry = recent.first { Calendar.current.isDate($0.day, inSameDayAs: today) }
        let sleepAverage = average(recent.map(\.sleepHours))
        let lateNights = Double(recent.filter(\.lateNight).count)
        return [
            sleepAverage,
            todayEntry?.sedentaryHours ?? 6,
            todayEntry?.waterCups ?? 6,
            Double(todayEntry?.mood ?? 3),
            Double(todayEntry?.steps ?? 6000) / 1000.0,
            lateNights,
            Double(streak(entries: entries, today: today)),
        ]
    }

    /// 7 日趋势的一句话解读（规则生成，不调用模型）。
    static func weeklyInsight(entries: [DailyEntry], today: Date = Date()) -> String {
        let recent = recent(entries, endingAt: today)
        guard recent.count >= 3 else {
            return "再记录 2–3 天，我就能看出你的作息规律了。"
        }
        let sleep = average(recent.map(\.sleepHours))
        let sedentary = average(recent.map(\.sedentaryHours))
        let lateNights = recent.filter(\.lateNight).count
        let steps = average(recent.map { Double($0.steps) })

        if lateNights >= 3 {
            return "这周有 \(lateNights) 天过了 0 点才睡，平均睡眠 \(String(format: "%.1f", sleep)) 小时。睡眠债会直接压低白天的注意力和情绪，优先把入睡时间提前 30 分钟。"
        }
        if sedentary >= 8 {
            return "平均每天久坐 \(String(format: "%.1f", sedentary)) 小时，步数只有 \(Int(steps)) 步。久坐时长是这个星期最拖后腿的一项，建议每小时起身一次。"
        }
        if sleep < 6.5 {
            return "平均睡眠只有 \(String(format: "%.1f", sleep)) 小时，低于恢复所需的 7 小时。先把睡眠补回来，其他指标才有意义。"
        }
        if steps < 5000 {
            return "这周平均 \(Int(steps)) 步，活动量偏少。不用去健身房，每天多走 2000 步就能明显改善精力。"
        }
        return "这周整体状态不错：睡眠 \(String(format: "%.1f", sleep)) 小时、日均 \(Int(steps)) 步。保持现在的节奏，别让周末打乱作息。"
    }
}
