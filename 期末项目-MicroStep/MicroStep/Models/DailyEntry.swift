import Foundation

/// 一天的健康快照。字段刻意做得少：打卡越轻，越可能坚持。
struct DailyEntry: Codable, Identifiable, Equatable {
    var id: UUID
    var day: Date
    var sleepHours: Double
    var sedentaryHours: Double
    var waterCups: Double
    var mood: Int          // 1...5
    var steps: Int
    var lateNight: Bool
    var adviceCompleted: Bool
    var adviceFocus: String?

    init(
        id: UUID = UUID(),
        day: Date,
        sleepHours: Double = 7,
        sedentaryHours: Double = 6,
        waterCups: Double = 6,
        mood: Int = 3,
        steps: Int = 6000,
        lateNight: Bool = false,
        adviceCompleted: Bool = false,
        adviceFocus: String? = nil
    ) {
        self.id = id
        self.day = Calendar.current.startOfDay(for: day)
        self.sleepHours = sleepHours
        self.sedentaryHours = sedentaryHours
        self.waterCups = waterCups
        self.mood = mood
        self.steps = steps
        self.lateNight = lateNight
        self.adviceCompleted = adviceCompleted
        self.adviceFocus = adviceFocus
    }
}

/// 一次 AI 教练建议。
struct Advice: Identifiable, Equatable {
    enum Focus: String, Codable, CaseIterable {
        case restore, move, hydrate, maintain
    }

    var id = UUID()
    var focus: Focus
    var confidence: Double
    var title: String
    var why: String
    var actions: [String]
    var spokenText: String
    var createdAt = Date()

    /// 供存档的轻量描述。
    var focusRaw: String { focus.rawValue }
}
