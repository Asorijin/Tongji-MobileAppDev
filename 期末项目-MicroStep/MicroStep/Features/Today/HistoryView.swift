import SwiftUI

/// 往日记录面板：从「今日」右上角的天数进入，只读查看最近 20 天。
struct HistoryView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.dismiss) private var dismiss

    @State private var selected: DailyEntry?

    private var entries: [DailyEntry] {
        Array(env.store.entries.sorted { $0.day > $1.day }.prefix(20))
    }

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "calendar")
                            .font(.system(size: 44))
                            .foregroundStyle(.secondary)
                        Text("还没有往日记录")
                            .font(.headline)
                        Text("完成一次打卡后，这里会按日期列出你的记录。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        Section {
                            ForEach(entries) { entry in
                                Button {
                                    selected = entry
                                } label: {
                                    row(entry)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("history-row-\(dayKey(entry.day))")
                            }
                        } header: {
                            Text("最近 20 天")
                        } footer: {
                            Text("只有当天可以修改；往日数据在这里只能查看。")
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("往日记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .accessibilityIdentifier("history-close")
                }
            }
            .sheet(item: $selected) { entry in
                HistoryDayView(entry: entry)
            }
        }
    }

    private func row(_ entry: DailyEntry) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.day.formatted(.dateTime.month().day().weekday(.short).locale(Locale(identifier: "zh_CN"))))
                    .font(.subheadline.weight(.semibold))
                Text("睡眠 \(String(format: "%.1f", entry.sleepHours))h · 饮水 \(Int(entry.waterCups)) 杯 · \(entry.steps) 步")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if entry.adviceCompleted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Theme.mint)
            }
            if let focus = entry.adviceFocus, let kind = Advice.Focus(rawValue: focus) {
                Text(Theme.name(for: kind))
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Theme.color(for: kind).opacity(0.18)))
                    .foregroundStyle(Theme.color(for: kind))
            }
            Image(systemName: "chevron.right")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }

    private func dayKey(_ day: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        return formatter.string(from: day)
    }
}

/// 往日只读详情。
struct HistoryDayView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.dismiss) private var dismiss

    let entry: DailyEntry

    private var isCurrentDay: Bool {
        Calendar.current.isDate(entry.day, inSameDayAs: env.currentDay)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("睡眠", value: String(format: "%.1f 小时", entry.sleepHours))
                    LabeledContent("久坐", value: String(format: "%.1f 小时", entry.sedentaryHours))
                    LabeledContent("饮水", value: "\(Int(entry.waterCups)) 杯")
                    LabeledContent("步数", value: "\(entry.steps) 步")
                    LabeledContent("心情", value: moodWord(entry.mood))
                    LabeledContent("熬夜", value: entry.lateNight ? "是" : "否")
                } header: {
                    Text(entry.day.formatted(.dateTime.year().month().day().weekday(.wide).locale(Locale(identifier: "zh_CN"))))
                }

                Section("当日建议") {
                    if let focus = entry.adviceFocus, let kind = Advice.Focus(rawValue: focus) {
                        LabeledContent("方向", value: Theme.name(for: kind))
                        LabeledContent("完成情况", value: entry.adviceCompleted ? "已完成" : "未完成")
                    } else {
                        Text("当天没有生成建议")
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Text(isCurrentDay ? "这是当前日期，请在「今日」页修改数据。" : "往日记录只读，不可修改。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("记录详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private func moodWord(_ score: Int) -> String {
        ["", "很差", "偏低", "一般", "不错", "很好"][max(1, min(5, score))]
    }
}
