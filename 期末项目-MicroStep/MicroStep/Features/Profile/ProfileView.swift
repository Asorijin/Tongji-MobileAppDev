import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var env: AppEnvironment

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(env.store.personas) { persona in
                        Button {
                            env.store.apply(persona: persona)
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(persona.name)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(persona.summary)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if env.store.activePersonaID == persona.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Theme.mint)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .accessibilityIdentifier("persona-\(persona.id)")
                    }
                } header: {
                    Text("用户演示案例")
                } footer: {
                    Text("切换案例会替换本地记录，用来演示同一套模型如何对不同生活状态给出不同建议。")
                }

                Section("端侧 AI") {
                    LabeledContent("模型状态") {
                        Text(env.modelAvailable ? "已加载（CoreML）" : "未加载，使用规则回退")
                            .foregroundStyle(env.modelAvailable ? Theme.mint : Theme.amber)
                    }
                    LabeledContent("推理位置", value: "设备本地 · CPU")
                    LabeledContent("模型结构", value: "7 维特征 → 4 类建议")
                    VStack(alignment: .leading, spacing: 6) {
                        Text("输入特征").font(.caption).foregroundStyle(.secondary)
                        ForEach(HealthMetrics.modelFeatureNames, id: \.self) { name in
                            Text("· \(name)").font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }

                Section {
                    Button {
                        env.developerMode.toggle()
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("开发者模式")
                                    .foregroundStyle(.primary)
                                Text("在「今日」底部显示日期前进/后退，用于测试时间相关功能。")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: env.developerMode ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(env.developerMode ? Theme.mint : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("developer-mode-toggle")
                } header: {
                    Text("开发者")
                }

                Section("关于") {
                    LabeledContent("版本", value: "1.0 (1)")
                    LabeledContent("数据", value: "本地")
                    VStack(alignment: .leading, spacing: 6) {
                        Text("微步 MicroStep")
                            .font(.subheadline.weight(.semibold))
                        Text("把健康数据翻译成「今天只做一件事」。记录 30 秒，建议一条，陪伴一整周。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section {
                    Button(role: .destructive) {
                        env.store.reset()
                    } label: {
                        Text("清空本地记录")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .tint(Theme.mint)
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
