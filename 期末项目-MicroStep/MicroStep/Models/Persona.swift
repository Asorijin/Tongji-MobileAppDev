import Foundation

/// 演示用的案例档案：同一套模型在不同生命状态下给出不同建议。
struct Persona: Codable, Identifiable, Equatable {
    struct Day: Codable, Equatable {
        var offset: Int            // 相对今天的天数，-13 = 两周前
        var sleepHours: Double
        var sedentaryHours: Double
        var waterCups: Double
        var mood: Int
        var steps: Int
        var lateNight: Bool
        /// 该天已经生成过的建议方向（往日默认有）
        var adviceFocus: String?
        /// 该天是否已完成打卡（往日默认完成）
        var adviceCompleted: Bool?
    }

    var id: String
    var name: String
    var summary: String
    var days: [Day]
}

/// 内置案例：与 `Resources/sample_data.json` 对应。
struct PersonaCatalog: Codable {
    var personas: [Persona]
}
