import XCTest
@testable import MicroStep

final class HealthMetricsTests: XCTestCase {
    private let calendar = Calendar(identifier: .gregorian)

    private func entry(daysAgo: Int, sleep: Double = 7, sedentary: Double = 6,
                       water: Double = 6, mood: Int = 3, steps: Int = 6000,
                       lateNight: Bool = false, completed: Bool = false) -> DailyEntry {
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: calendar.startOfDay(for: Date()))!
        return DailyEntry(day: day, sleepHours: sleep, sedentaryHours: sedentary,
                          waterCups: water, mood: mood, steps: steps,
                          lateNight: lateNight, adviceCompleted: completed)
    }

    func testStreakCountsConsecutiveDaysIncludingToday() {
        let entries = [
            entry(daysAgo: 0, completed: true),
            entry(daysAgo: 1, completed: true),
            entry(daysAgo: 2, completed: true),
            entry(daysAgo: 4, completed: true),
        ]
        XCTAssertEqual(HealthMetrics.streak(entries: entries), 3)
    }

    func testStreakRequiresTodayCompleted() {
        // 今天未完成（含无记录）按 0 计，不把昨天的连续天数显示成今天
        let missingToday = [entry(daysAgo: 1, completed: true), entry(daysAgo: 2, completed: true)]
        XCTAssertEqual(HealthMetrics.streak(entries: missingToday), 0)
        // 只统计标记为已完成的连续日期，中间任何一天取消完成都会断开
        let broken = [
            entry(daysAgo: 0, completed: true),
            entry(daysAgo: 1, completed: false),
            entry(daysAgo: 2, completed: true),
        ]
        XCTAssertEqual(HealthMetrics.streak(entries: broken), 1)
    }

    func testRecentReturnsAscendingWindow() {
        let entries = [entry(daysAgo: 1), entry(daysAgo: 9), entry(daysAgo: 3)]
        let recent = HealthMetrics.recent(entries)
        XCTAssertEqual(recent.count, 2)
        XCTAssertEqual(recent.map(\.day), recent.map(\.day).sorted())
    }

    func testRadarClampsToUnitRange() {
        let entries = [entry(daysAgo: 0, sleep: 12, sedentary: 0, water: 20, mood: 5, steps: 30000)]
        let axes = HealthMetrics.radar(entries: entries)
        XCTAssertEqual(axes.count, 5)
        for axis in axes {
            XCTAssertGreaterThanOrEqual(axis.value, 0)
            XCTAssertLessThanOrEqual(axis.value, 1)
        }
        XCTAssertEqual(axes.first { $0.name == "睡眠" }!.value, 1, accuracy: 0.001)
    }

    func testModelFeaturesUseExpectedOrder() {
        let entries = [entry(daysAgo: 0, sleep: 6, sedentary: 9, water: 4, mood: 2, steps: 5000, lateNight: true, completed: true)]
        let features = HealthMetrics.modelFeatures(entries: entries)
        XCTAssertEqual(features.count, 7)
        XCTAssertEqual(features[0], 6, accuracy: 0.001)   // 近 7 日平均睡眠
        XCTAssertEqual(features[1], 9, accuracy: 0.001)   // 今日久坐
        XCTAssertEqual(features[5], 1, accuracy: 0.001)   // 熬夜次数
        XCTAssertEqual(features[6], 1, accuracy: 0.001)   // 连续打卡（今天已完成）
    }

    func testWeeklyInsightMentionsLateNights() {
        let entries = (0..<5).map { entry(daysAgo: $0, lateNight: true) }
        XCTAssertTrue(HealthMetrics.weeklyInsight(entries: entries).contains("0 点"))
    }
}

final class AdviceEngineTests: XCTestCase {
    private let calendar = Calendar(identifier: .gregorian)

    private func entry(daysAgo: Int, sleep: Double, sedentary: Double, water: Double,
                       mood: Int, steps: Int, lateNight: Bool = false) -> DailyEntry {
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: calendar.startOfDay(for: Date()))!
        return DailyEntry(day: day, sleepHours: sleep, sedentaryHours: sedentary,
                          waterCups: water, mood: mood, steps: steps, lateNight: lateNight)
    }

    func testLateNightHeavyUserGetsRestore() {
        let entries = (0..<5).map { entry(daysAgo: $0, sleep: 5.6, sedentary: 9, water: 3, mood: 2, steps: 3000, lateNight: true) }
        XCTAssertEqual(AdviceEngine.ruleBasedFocus(entries: entries), .restore)
    }

    func testSedentaryUserGetsMove() {
        let entries = (0..<5).map { entry(daysAgo: $0, sleep: 7.2, sedentary: 10, water: 6, mood: 3, steps: 4000) }
        XCTAssertEqual(AdviceEngine.ruleBasedFocus(entries: entries), .move)
    }

    func testLowWaterGetsHydrate() {
        let entries = (0..<5).map { entry(daysAgo: $0, sleep: 7.5, sedentary: 5, water: 3, mood: 4, steps: 8000) }
        XCTAssertEqual(AdviceEngine.ruleBasedFocus(entries: entries), .hydrate)
    }

    func testBalancedUserGetsMaintain() {
        let entries = (0..<5).map { entry(daysAgo: $0, sleep: 7.8, sedentary: 5, water: 8, mood: 4, steps: 9000) }
        XCTAssertEqual(AdviceEngine.ruleBasedFocus(entries: entries), .maintain)
    }

    func testAdviceCarriesRealNumbersIntoText() {
        let entries = (0..<5).map { entry(daysAgo: $0, sleep: 5.4, sedentary: 9, water: 3, mood: 2, steps: 2000, lateNight: true) }
        let advice = AdviceEngine.make(focus: .restore, confidence: 0.8, entries: entries, weather: nil)
        XCTAssertTrue(advice.why.contains("5.4"))
        XCTAssertFalse(advice.actions.isEmpty)
        XCTAssertTrue(advice.spokenText.contains(advice.title))
    }

    func testBadAirQualityReplacesOutdoorAdvice() {
        let entries = [entry(daysAgo: 0, sleep: 7, sedentary: 9, water: 6, mood: 3, steps: 3000)]
        let weather = WeatherSnapshot(temperature: 28, humidity: 60, aqi: 180, fetchedAt: Date(), isLive: true)
        let advice = AdviceEngine.make(focus: .move, confidence: 0.7, entries: entries, weather: weather)
        XCTAssertTrue(advice.actions.last?.contains("室内") ?? false)
    }
}
