#!/usr/bin/env python3
"""训练并导出端侧建议分类模型 AdviceClassifier.mlmodel。

做法：
1. 用规则生成合成标注（标签规则与 App 的 ruleBasedFocus 一致，再注入噪声）；
2. 训练 7 → 4 的 softmax 线性分类器（numpy 手写梯度下降，不依赖 sklearn）；
3. 把标准化参数折回权重，模型直接吃原始特征，App 侧无需预处理；
4. 用 coremltools 导出 CoreML 模型，并写出权重元数据供文档与界面展示。

线性模型的解释性是这个选择的主要理由：
每个类别的权重可以直接说明「为什么给了这条建议」。
"""
import json
from pathlib import Path

import coremltools as ct
import numpy as np
from coremltools.models import datatypes
from coremltools.models.neural_network import NeuralNetworkBuilder

SEED = 20261210
LABELS = ["restore", "move", "hydrate", "maintain"]   # 必须与 Swift 的 focusOrder 一致
FEATURE_NAMES = [
    "sleep_avg_7d", "sedentary_today", "water_today", "mood_today",
    "steps_k_today", "late_nights_7d", "streak_days",
]
ROOT = Path(__file__).resolve().parent.parent
OUT_MODEL = ROOT / "MicroStep" / "Resources" / "AdviceClassifier.mlmodel"
OUT_META = ROOT / "MicroStep" / "Resources" / "model_meta.json"
OUT_PREVIEW = ROOT / "Tools" / "training_preview.json"


def label_sample(rng, sleep, late, sedentary, water, steps_k):
    """带噪声的标注规则：真实使用中，阈值附近本来就是模糊的。"""
    score = np.array([
        2.4 * (6.5 - sleep) + 0.55 * late + rng.normal(0, 0.45),      # restore
        0.30 * (sedentary - 8) + 1.1 * (5 - steps_k) + rng.normal(0, 0.45),  # move
        1.6 * (5 - water) + rng.normal(0, 0.45),                      # hydrate
        0.0,                                                          # maintain 作为基线
    ])
    return int(np.argmax(score))


def make_dataset(n=4000):
    rng = np.random.default_rng(SEED)
    rows, labels = [], []
    for _ in range(n):
        sleep = np.clip(rng.normal(7.0, 1.15), 4.0, 9.5)
        late_prob = np.clip((7.6 - sleep) / 2.2, 0.02, 0.9)
        late = rng.binomial(7, late_prob) / 1.0
        sedentary = np.clip(rng.normal(6.8, 2.6), 1.0, 12.0)
        water = np.clip(rng.normal(5.8, 2.0), 0.5, 10.0)
        steps_k = np.clip(rng.normal(6.5, 2.6), 0.5, 15.0)
        mood = np.clip(round(3 + (sleep - 7) * 0.6 + (steps_k - 6) * 0.12 + rng.normal(0, 0.7)), 1, 5)
        streak = float(np.clip(rng.gamma(2.0, 4.0), 0, 60))
        rows.append([sleep, sedentary, water, mood, steps_k, late, streak])
        labels.append(label_sample(rng, sleep, late, sedentary, water, steps_k))
    return np.array(rows, dtype=np.float64), np.array(labels, dtype=np.int64)


def softmax(z):
    z = z - z.max(axis=1, keepdims=True)
    e = np.exp(z)
    return e / e.sum(axis=1, keepdims=True)


def train(X, y, epochs=3000, lr=0.35, l2=1e-3):
    n, d = X.shape
    k = len(LABELS)
    rng = np.random.default_rng(SEED)
    W = rng.normal(0, 0.01, size=(d, k))
    b = np.zeros(k)
    Y = np.eye(k)[y]
    for _ in range(epochs):
        p = softmax(X @ W + b)
        grad_W = X.T @ (p - Y) / n + l2 * W
        grad_b = (p - Y).mean(axis=0)
        W -= lr * grad_W
        b -= lr * grad_b
    return W, b


def main():
    X, y = make_dataset()
    split = int(len(X) * 0.8)
    X_train, y_train = X[:split], y[:split]
    X_test, y_test = X[split:], y[split:]

    mean = X_train.mean(axis=0)
    std = X_train.std(axis=0)
    std[std == 0] = 1.0
    Xn = (X_train - mean) / std

    W_std, b_std = train(Xn, y_train)

    # 折回原始特征空间：W_eff = W/std, b_eff = b - sum(W * mean/std)
    W_eff = W_std / std[:, None]
    b_eff = b_std - (W_std * (mean / std)[:, None]).sum(axis=0)

    logits = ((X_test - mean) / std) @ W_std + b_std
    pred = logits.argmax(axis=1)
    accuracy = float((pred == y_test).mean())
    confusion = np.zeros((len(LABELS), len(LABELS)), dtype=int)
    for truth, guess in zip(y_test, pred):
        confusion[truth, guess] += 1

    input_features = [("input", datatypes.Array(len(FEATURE_NAMES)))]
    output_features = [("logits", datatypes.Array(len(LABELS)))]
    builder = NeuralNetworkBuilder(input_features, output_features)
    # W 的形状是 (output_channels, input_channels)
    builder.add_inner_product(
        "fc",
        W_eff.T.astype(np.float32),
        b_eff.astype(np.float32),
        len(FEATURE_NAMES),
        len(LABELS),
        True,
        "input",
        "logits",
    )

    spec = builder.spec
    spec.description.metadata.author = "MicroStep"
    spec.description.metadata.shortDescription = "7 维健康特征 → 4 类今日建议（线性 softmax）"
    spec.description.metadata.versionString = "1.0"
    model = ct.models.MLModel(spec)
    model.save(str(OUT_MODEL))

    meta = {
        "labels": LABELS,
        "featureNames": FEATURE_NAMES,
        "weights": W_eff.tolist(),
        "bias": b_eff.tolist(),
        "trainSamples": int(split),
        "testSamples": int(len(X) - split),
        "accuracy": accuracy,
        "confusion": confusion.tolist(),
        "seed": SEED,
    }
    OUT_META.write_text(json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8")
    OUT_PREVIEW.write_text(
        json.dumps(
            {
                "accuracy": accuracy,
                "confusion": confusion.tolist(),
                "labels": LABELS,
            },
            ensure_ascii=False,
            indent=2,
        ),
        encoding="utf-8",
    )

    print(f"model  -> {OUT_MODEL}")
    print(f"meta   -> {OUT_META}")
    print(f"test accuracy: {accuracy:.3f}")
    print("confusion matrix (rows=truth, cols=pred):")
    print(confusion)
    # 三个案例的预测，便于人工核对演示效果
    cases = {
        "student": [5.8, 9.4, 3.0, 2, 3.2, 5, 4],
        "intern": [7.0, 10.2, 5.0, 3, 4.5, 1, 4],
        "balanced": [7.9, 4.8, 8.0, 4, 9.5, 0, 14],
    }
    for name, features in cases.items():
        z = (np.array(features) - mean) / std
        p = softmax((z @ W_std + b_std)[None, :])[0]
        print(f"{name:9s} -> {LABELS[int(p.argmax())]:9s} {dict(zip(LABELS, np.round(p, 3)))}")


if __name__ == "__main__":
    main()
