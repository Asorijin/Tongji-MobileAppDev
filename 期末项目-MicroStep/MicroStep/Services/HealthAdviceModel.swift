import CoreML
import Foundation

/// CoreML 推理封装。
///
/// 模型是一个 7 → 4 的线性分类器（见 `Tools/train_advice_model.py`）：
/// 输入 7 个可解释的健康特征，输出 4 个建议类别的 logits，softmax 在 App 侧完成。
/// 选线性模型不是为了省事，而是为了让「为什么给这条建议」可以追溯到权重。
final class HealthAdviceModel {
    /// 与训练脚本 `LABELS` 顺序严格一致。
    static let focusOrder: [Advice.Focus] = [.restore, .move, .hydrate, .maintain]

    private let model: MLModel?
    private let inputName = "input"
    private let outputName = "logits"

    init(bundle: Bundle = .main) {
        let configuration = MLModelConfiguration()
        configuration.computeUnits = .cpuOnly   // 模拟器上最稳，且推理耗时 < 1 ms，无需 GPU
        if let url = bundle.url(forResource: "AdviceClassifier", withExtension: "mlmodelc"),
           let loaded = try? MLModel(contentsOf: url, configuration: configuration) {
            model = loaded
        } else {
            model = nil
        }
    }

    var isAvailable: Bool { model != nil }

    /// 返回各类别概率（顺序同 `focusOrder`）；模型缺失时抛错，由调用方回退到规则版本。
    func probabilities(features: [Double]) throws -> [Double] {
        guard let model else { throw ModelError.notLoaded }
        guard features.count == 7 else { throw ModelError.badInput }

        let array = try MLMultiArray(shape: [7], dataType: .double)
        for (index, value) in features.enumerated() {
            array[index] = NSNumber(value: value)
        }
        let provider = try MLDictionaryFeatureProvider(dictionary: [inputName: MLFeatureValue(multiArray: array)])
        let output = try model.prediction(from: provider)
        guard let logits = output.featureValue(for: outputName)?.multiArrayValue else {
            throw ModelError.badOutput
        }

        let values = (0..<logits.count).map { logits[$0].doubleValue }
        let maxValue = values.max() ?? 0
        let exps = values.map { exp($0 - maxValue) }
        let sum = exps.reduce(0, +)
        guard sum > 0 else { throw ModelError.badOutput }
        return exps.map { $0 / sum }
    }

    enum ModelError: Error, LocalizedError {
        case notLoaded
        case badInput
        case badOutput

        var errorDescription: String? {
            switch self {
            case .notLoaded: return "本地模型未加载"
            case .badInput: return "输入特征数量不正确"
            case .badOutput: return "模型输出无法解析"
            }
        }
    }
}
