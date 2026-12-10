#!/usr/bin/env python3
"""生成内置案例档案 sample_data.json（每个案例 20 天）。

三个案例覆盖三种典型状态：
- student：熬夜备考，睡眠债高、久坐、喝水少 → 模型应给「补觉优先」
- intern：久坐实习，作息尚可但活动量极低 → 模型应给「活动优先」
- balanced：作息规律，各项达标 → 模型应给「维持」

数据是合成的，固定随机种子，重复运行结果一致。
"""
import json
import random
from pathlib import Path

random.seed(20261210)

PERSONAS = [
    {
        "id": "student",
        "name": "熬夜备考学生",
        "summary": "23 岁 · 期末周 · 每天图书馆 9 小时",
        "focus": "restore",
        "profile": {
            "sleepHours": (5.2, 6.4),
            "sedentaryHours": (8.5, 11.0),
            "waterCups": (2, 4),
            "mood": (2, 3),
            "steps": (2200, 5200),
            "lateNightProb": 0.85,
        },
    },
    {
        "id": "intern",
        "name": "久坐实习新人",
        "summary": "24 岁 · 产品实习 · 通勤地铁 + 一天会议",
        "focus": "move",
        "profile": {
            "sleepHours": (6.6, 7.4),
            "sedentaryHours": (9.0, 11.5),
            "waterCups": (4, 6),
            "mood": (3, 4),
            "steps": (3000, 6000),
            "lateNightProb": 0.25,
        },
    },
    {
        "id": "balanced",
        "name": "规律作息用户",
        "summary": "26 岁 · 固定作息 · 每天步行通勤",
        "focus": "maintain",
        "profile": {
            "sleepHours": (7.4, 8.3),
            "sedentaryHours": (3.5, 6.0),
            "waterCups": (7, 9),
            "mood": (4, 5),
            "steps": (7800, 11500),
            "lateNightProb": 0.03,
        },
    },
]


def make_days(profile, focus):
    days = []
    for offset in range(-19, 1):
        days.append(
            {
                "offset": offset,
                "sleepHours": round(random.uniform(*profile["sleepHours"]), 1),
                "sedentaryHours": round(random.uniform(*profile["sedentaryHours"]), 1),
                "waterCups": round(random.uniform(*profile["waterCups"]) * 2) / 2,
                "mood": random.randint(*profile["mood"]),
                "steps": random.randrange(profile["steps"][0], profile["steps"][1], 100),
                "lateNight": random.random() < profile["lateNightProb"],
                # 往日数据默认“已生成建议 + 已完成”，今天保持待完成
                "adviceFocus": focus if offset < 0 else None,
                "adviceCompleted": offset < 0,
            }
        )
    return days


def main():
    catalog = {"personas": []}
    for persona in PERSONAS:
        catalog["personas"].append(
            {
                "id": persona["id"],
                "name": persona["name"],
                "summary": persona["summary"],
                "days": make_days(persona["profile"], persona["focus"]),
            }
        )
    out = Path(__file__).resolve().parent.parent / "MicroStep" / "Resources" / "sample_data.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(catalog, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"wrote {out}")


if __name__ == "__main__":
    main()
