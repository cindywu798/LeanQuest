# LeanQuest — Lean 4 证明工坊（原生 SwiftUI 通用苹果 App）

**LeanQuest** 是一款面向零基础到进阶学习者的原生 Apple 多平台 **Lean 4 定理证明学习 App**，支持 **iPhone（iOS 17+）**、**iPad（iPadOS 17+）** 与 **Mac（macOS 14+）**，提供离线实时证明推演、动态 Goal / Infoview 状态面板、移动端数学符号键盘栏与 16 节中文闯关课程。

## 核心亮点

- **4 大阶段 × 16 个中文互动关卡**：
  1. **初识 Lean 4**：`#check` / `#eval`、函数与柯里化、Curry-Howard 命题即类型、`rfl` 定义相等
  2. **命题逻辑与核心 Tactics**：`intro`、`apply`、`exact`、`constructor`、`rcases` / `obtain`、`cases`、`left` / `right`
  3. **等价、否定与量词**：双向等价 `↔`、否定 `¬` 与 `contradiction`、全称 `∀` 与存在 `∃`（`exists` / `use`）
  4. **等式重写与数学归纳法**：`rw` / `←` 反向重写、经典 `0 + n = n` 归纳证明、加法结合律 `add_assoc`、`ring` / `omega` / `simp` 自动化策略
- **实时 Lean Infoview 状态视图**：每输入或拼装一行 Tactic 实时刷新假设上下文、新增 `NEW` 标识、多子目标（如 `case zero` / `case succ`）标签切换，且支持点击任意历史步骤时光回溯查看当时的 Goal。
- **苹果移动端 Lean 4 专属符号键盘栏**：按「逻辑 / 证明 / 量词与集合 / 类型与数」分组一键输入 `∀ ∃ → ↔ ← ∧ ∨ ¬ ⊢ λ ℕ ⟨⟩ ·`，并附带桌面端 VS Code 反斜杠快捷键提示（编辑器同时支持输入 `\to ` 自动替换为 `→ `）。
- **Tactic 速查手册 & 每日打卡系统**：内置 19 条核心 / Mathlib 策略速查（含执行前后 Goal 对比、收藏与复制）、连续打卡日历、每日 XP 目标、成就徽章与错题本。

## 如何在 Mac 的 Xcode 中运行

1. 使用 **Xcode 15.4 或更高版本**（支持 iOS 17+ / macOS 14+）打开 [`LeanQuest.xcodeproj`](./LeanQuest.xcodeproj)。
2. 在顶部 Scheme 选择栏中选中 **LeanQuest**，目标设备可任选：
   - **iPhone 15 / 16 Pro Simulator**（紧凑屏底部 TabView 布局）
   - **iPad Pro Simulator**（宽屏 NavigationSplitView + 左右分栏工作台）
   - **My Mac**（原生 macOS 窗口应用）
3. 按下 **`⌘R`** 编译并运行；按下 **`⌘U`** 可运行 `LeanQuestTests` 单元测试（验证全部 16 关标准解与引擎规则）。
4. 如需在真机安装，请在 Xcode 中选中 `LeanQuest` Target → **Signing & Capabilities** → 选择你的 Apple Developer Team。

## 工程目录结构

```text
LeanQuest/
├── LeanQuest.xcodeproj/          # 原生 Multiplatform Xcode 工程（含 Shared Scheme）
├── project.yml                   # XcodeGen 工程描述文件（可选重新生成工程）
├── Package.swift                 # SwiftPM Core 库描述
├── LeanQuest/
│   ├── LeanQuestApp.swift        # 多平台 @main 入口
│   ├── ContentView.swift         # iPhone TabView / iPad & Mac NavigationSplitView 自适应导航
│   ├── Models/                   # 课程、证明目标、Infoview 状态、速查与进度模型
│   ├── Engine/                   # 表达式解析、Tactic 证明状态机（含多项式展开 ring）与语法高亮
│   ├── Data/                     # 4 章 16 关中文课程与 Tactic 速查手册
│   ├── ViewModels/               # @Observable AppStore（UserDefaults 持久化）与关卡会话管理
│   ├── Views/                    # 闯关地图、沉浸学习页、证明工作台、Infoview、符号栏、打卡统计
│   └── Assets.xcassets/          # 自适应 AccentColor 与高清 1024×1024 AppIcon
└── Tests/LeanQuestTests/         # XCTest 自动化单元测试
```
