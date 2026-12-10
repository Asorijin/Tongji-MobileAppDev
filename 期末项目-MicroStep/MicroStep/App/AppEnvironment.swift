import Combine
import Foundation

/// 应用级依赖容器。
@MainActor
final class AppEnvironment: ObservableObject {
    let store: HealthStore
    let model: HealthAdviceModel
    let speech: SpeechService

    @Published var weather: WeatherSnapshot?
    @Published var weatherIsLoading = false
    @Published private(set) var showCompletionCelebration = false
    /// 开发者模式下的日期偏移（0 = 今天，-1 = 昨天）。只影响「今日」与历史查看。
    @Published private(set) var dayOffset = 0
    @Published var developerMode: Bool {
        didSet {
            UserDefaults.standard.set(developerMode, forKey: "microstep.developerMode")
            if !developerMode { resetDay() }
        }
    }

    private var celebrationTask: Task<Void, Never>?

    init(store: HealthStore? = nil,
         model: HealthAdviceModel? = nil,
         speech: SpeechService? = nil) {
        let store = store ?? HealthStore()
        self.store = store
        self.developerMode = UserDefaults.standard.bool(forKey: "microstep.developerMode")
        // UI 测试固定起点：开发者模式不跨用例继承
        if ProcessInfo.processInfo.arguments.contains("-uiTestReset") {
            self.developerMode = false
        }
        self.model = model ?? HealthAdviceModel()
        self.speech = speech ?? SpeechService()
        // HealthStore / SpeechService 都是独立 ObservableObject，外层需要转发变化，
        // 否则「停止播报」这类按钮拿不到最新状态。
        store.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        let speech = self.speech
        speech.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    private var cancellables: Set<AnyCancellable> = []

    var modelAvailable: Bool { model.isAvailable }

    var currentDay: Date {
        let calendar = Calendar.current
        let base = calendar.startOfDay(for: Date())
        return calendar.date(byAdding: .day, value: dayOffset, to: base) ?? base
    }

    func shiftDay(by delta: Int) {
        dayOffset = min(0, max(-30, dayOffset + delta))
    }

    func resetDay() {
        dayOffset = 0
    }

    /// 只在「待完成 → 完成」时调用一次；立即出现，2 秒后自动消失。
    func celebrateCompletion() {
        celebrationTask?.cancel()
        showCompletionCelebration = true
        celebrationTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            showCompletionCelebration = false
        }
    }

    func dismissCelebration() {
        celebrationTask?.cancel()
        showCompletionCelebration = false
    }

    func refreshWeather() async {
        guard weather == nil, !weatherIsLoading else { return }
        weatherIsLoading = true
        let snapshot = await WeatherService.shared.snapshot()
        weather = snapshot
        weatherIsLoading = false
    }

    /// 生成建议：优先走端侧模型，模型缺失时回退到规则，保证演示不中断。
    func makeAdvice(entries: [DailyEntry], today: Date = Date()) async -> (Advice, Bool) {
        let features = HealthMetrics.modelFeatures(entries: entries, today: today)
        if let probabilities = try? model.probabilities(features: features),
           let best = probabilities.enumerated().max(by: { $0.element < $1.element }) {
            let focus = HealthAdviceModel.focusOrder[best.offset]
            return (AdviceEngine.make(focus: focus, confidence: best.element, entries: entries, today: today, weather: weather), true)
        }
        let focus = AdviceEngine.ruleBasedFocus(entries: entries, today: today)
        return (AdviceEngine.make(focus: focus, confidence: 0.4, entries: entries, today: today, weather: weather), false)
    }
}
