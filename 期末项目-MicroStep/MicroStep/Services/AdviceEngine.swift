import Foundation

/// 把「模型给出的类别」翻译成「今天做什么」。
///
/// 模型只负责选方向（补觉 / 活动 / 补水 / 维持），文案由这里的模板结合真实数据生成，
/// 所以每一条建议里的数字都来自用户自己的记录，不是编出来的。
enum AdviceEngine {
    static func make(
        focus: Advice.Focus,
        confidence: Double,
        entries: [DailyEntry],
        today: Date = Date(),
        weather: WeatherSnapshot?
    ) -> Advice {
        let recent = HealthMetrics.recent(entries, endingAt: today)
        let sleepAvg = HealthMetrics.average(recent.map(\.sleepHours))
        let lateNights = recent.filter(\.lateNight).count
        let today = recent.last
        let sedentary = today?.sedentaryHours ?? 0
        let steps = today?.steps ?? 0
        let water = today?.waterCups ?? 0

        var title = ""
        var why = ""
        var actions: [String] = []

        switch focus {
        case .restore:
            title = "今天先补觉，别的都可以往后放"
            why = "近 7 天平均睡眠 \(one(sleepAvg)) 小时，其中 \(lateNights) 天过了 0 点才睡。睡眠不足会先拖垮注意力和情绪，这时候加运动量只会更累。"
            actions = [
                "午休 20 分钟，不要超过 30 分钟",
                "今晚 23:30 把手机放到够不到的地方",
                "睡前 1 小时把灯光调暗，代替刷手机",
            ]
        case .move:
            title = "今天只做一件事：每小时站起来 2 分钟"
            why = "今天已经久坐 \(one(sedentary)) 小时，步数 \(steps) 步。久坐超过 8 小时后，血糖和颈肩负担都会明显变差。"
            actions = [
                "设一个每小时响一次的提醒，起身接水",
                "晚饭后散步 10 分钟，不用换运动服",
                "如果通勤不足 3000 步，提前一站下车",
            ]
        case .hydrate:
            title = "把水杯放到手边，先喝一杯"
            why = "今天饮水只有 \(one(water)) 杯。缺水最先影响的是注意力和头痛，而不是口渴本身。"
            actions = [
                "现在喝 200 ml，之后每 2 小时一杯",
                "把水杯换成看得见的透明杯",
                "下午用淡茶或无糖气泡水替换含糖饮料",
            ]
        case .maintain:
            title = "状态不错，保持今天的节奏就好"
            why = "近 7 天平均睡眠 \(one(sleepAvg)) 小时、熬夜 \(lateNights) 次，各项指标都在健康区间。维持比冲刺更难，今天不需要额外加码。"
            actions = [
                "按平常的时间吃饭和睡觉",
                "当天完成一次 15 分钟的轻活动",
                "睡前花 1 分钟记录今天的心情",
            ]
        }

        if let weather {
            if let aqi = weather.aqi, aqi > 100 {
                actions.append("今天空气质量一般（AQI \(aqi)），改在室内活动")
            } else if weather.temperature >= 33 {
                actions.append("今天 \(Int(weather.temperature))°C，户外活动放到早晚")
            }
        }

        let spoken = "\(title)。\(why) 今天先做这一件：\(actions.first ?? "")"

        return Advice(
            focus: focus,
            confidence: confidence,
            title: title,
            why: why,
            actions: actions,
            spokenText: spoken
        )
    }

    /// 模型不可用时的规则回退，保证演示不中断。
    static func ruleBasedFocus(entries: [DailyEntry], today: Date = Date()) -> Advice.Focus {
        let recent = HealthMetrics.recent(entries, endingAt: today)
        guard !recent.isEmpty else { return .maintain }
        let lateNights = recent.filter(\.lateNight).count
        let sleepAvg = HealthMetrics.average(recent.map(\.sleepHours))
        let sedentary = recent.last?.sedentaryHours ?? 0
        let steps = recent.last?.steps ?? 0
        let water = recent.last?.waterCups ?? 0

        if sleepAvg < 6.5 || lateNights >= 3 { return .restore }
        if sedentary >= 8 || steps < 5000 { return .move }
        if water < 5 { return .hydrate }
        return .maintain
    }

    private static func one(_ value: Double) -> String {
        String(format: "%.1f", value)
    }
}
