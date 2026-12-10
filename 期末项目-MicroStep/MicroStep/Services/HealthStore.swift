import Foundation
import Combine

/// 本地存储：一个 JSON 文件 + 内置案例档案。没有账号、没有云同步，演示时也不依赖网络。
@MainActor
final class HealthStore: ObservableObject {
    @Published private(set) var entries: [DailyEntry] = []
    @Published private(set) var personas: [Persona] = []
    @Published private(set) var activePersonaID: String?

    private let fileURL: URL
    private let calendar = Calendar.current

    struct Persisted: Codable {
        var entries: [DailyEntry]
        var activePersonaID: String?
    }

    init(fileURL: URL? = nil) {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let directory = base.appendingPathComponent("MicroStep", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let resolvedURL = fileURL ?? directory.appendingPathComponent("store.json")
        self.fileURL = resolvedURL
        // UI 测试用固定起点：清空本地存档，回到默认案例。
        if ProcessInfo.processInfo.arguments.contains("-uiTestReset") {
            try? FileManager.default.removeItem(at: resolvedURL)
        }
        self.personas = Self.loadPersonas()
        load()
    }

    // MARK: - 读取

    var today: DailyEntry? {
        entries.first { calendar.isDate($0.day, inSameDayAs: Date()) }
    }

    var streak: Int {
        HealthMetrics.streak(entries: entries)
    }

    var recentSeven: [DailyEntry] {
        HealthMetrics.recent(entries)
    }

    func entry(on day: Date) -> DailyEntry? {
        entries.first { calendar.isDate($0.day, inSameDayAs: day) }
    }

    var activePersona: Persona? {
        personas.first { $0.id == activePersonaID }
    }

    // MARK: - 写入

    func upsert(_ entry: DailyEntry) {
        let normalized = DailyEntry(
            id: entry.id, day: entry.day, sleepHours: entry.sleepHours,
            sedentaryHours: entry.sedentaryHours, waterCups: entry.waterCups,
            mood: entry.mood, steps: entry.steps, lateNight: entry.lateNight,
            adviceCompleted: entry.adviceCompleted, adviceFocus: entry.adviceFocus
        )
        if let index = entries.firstIndex(where: { calendar.isDate($0.day, inSameDayAs: normalized.day) }) {
            entries[index] = normalized
        } else {
            entries.append(normalized)
        }
        entries.sort { $0.day < $1.day }
        save()
    }

    /// 切换案例档案：清空现有记录，写入该档案的 20 天数据。
    func apply(persona: Persona) {
        let today = calendar.startOfDay(for: Date())
        var built: [DailyEntry] = []
        for day in persona.days.sorted(by: { $0.offset < $1.offset }) {
            guard let date = calendar.date(byAdding: .day, value: day.offset, to: today) else { continue }
            var entry = DailyEntry(
                day: date,
                sleepHours: day.sleepHours,
                sedentaryHours: day.sedentaryHours,
                waterCups: day.waterCups,
                mood: day.mood,
                steps: day.steps,
                lateNight: day.lateNight
            )
            if let focus = day.adviceFocus {
                entry.adviceFocus = focus
            } else if day.offset < 0 {
                entry.adviceFocus = AdviceEngine.ruleBasedFocus(entries: built + [entry], today: date).rawValue
            }
            if let completed = day.adviceCompleted {
                entry.adviceCompleted = completed
            } else if day.offset < 0 {
                entry.adviceCompleted = true
            }
            built.append(entry)
        }
        entries = built
        activePersonaID = persona.id
        save()
    }

    func reset() {
        entries = []
        activePersonaID = nil
        save()
    }

    // MARK: - 持久化

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let persisted = try? JSONDecoder().decode(Persisted.self, from: data) else {
            if let fallback = personas.first(where: { $0.id == "student" }) ?? personas.first {
                apply(persona: fallback)
            }
            return
        }
        entries = persisted.entries.sorted { $0.day < $1.day }
        activePersonaID = persisted.activePersonaID
        backfillPastDays()
    }

    /// 往日记录一律视为“已生成建议 + 已完成”：
    /// 老存档（或从旧版本升级）里的过去日期补齐完成状态与建议方向。
    private func backfillPastDays() {
        let today = calendar.startOfDay(for: Date())
        var changed = false
        for index in entries.indices where entries[index].day < today {
            if entries[index].adviceFocus == nil {
                let focus = AdviceEngine.ruleBasedFocus(
                    entries: Array(entries.prefix(index + 1)),
                    today: entries[index].day
                )
                entries[index].adviceFocus = focus.rawValue
                changed = true
            }
            if !entries[index].adviceCompleted {
                entries[index].adviceCompleted = true
                changed = true
            }
        }
        if changed { save() }
    }

    private func save() {
        let persisted = Persisted(entries: entries, activePersonaID: activePersonaID)
        guard let data = try? JSONEncoder().encode(persisted) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private static func loadPersonas() -> [Persona] {
        guard let url = Bundle.main.url(forResource: "sample_data", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let catalog = try? JSONDecoder().decode(PersonaCatalog.self, from: data) else {
            return []
        }
        return catalog.personas
    }
}
