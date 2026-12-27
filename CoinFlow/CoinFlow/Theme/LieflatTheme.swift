// LieflatTheme.swift
//
// CoinFlow · Lieflat Mono 主题
//
// 规则来源：~/.claude/skills/lieflat-charts（SKILL.md / mono-tokens.js / color-presets.js）
// - 纸灰底 + 炭黑墨 + 灰阶 ladder，无渐变、无阴影、无发光
// - 单套预设：灰黑 Mono / 青瓷蓝 Porcelain / 椰林绿 Palm / 编辑部红 Wire
// - 综合 Auto（默认）：chrome 保持灰黑，图表/模板按语义取用四套预设，同一视图绝不混用
// - 明度即数据：越重要越黑（或用主色），每张图只允许一个强调主角
// - 动效：quarticOut 快进快停、不弹跳；reduced-motion 全部降级为静态终态

import SwiftUI

// MARK: - 色彩体系（综合 + 4 套）

enum LieflatColorSystem: String, CaseIterable, Identifiable {
    case auto       // 默认综合：按模板自动分配四套预设
    case mono       // 灰黑
    case porcelain  // 青瓷蓝
    case palm       // 椰林绿
    case wire       // 编辑部红

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .auto:      return "综合 Auto"
        case .mono:      return "灰黑 Mono"
        case .porcelain: return "青瓷蓝 Porcelain"
        case .palm:      return "椰林绿 Palm"
        case .wire:      return "编辑部红 Wire"
        }
    }

    var shortName: String {
        switch self {
        case .auto:      return "综合"
        case .mono:      return "灰黑"
        case .porcelain: return "青瓷蓝"
        case .palm:      return "椰林绿"
        case .wire:      return "编辑部红"
        }
    }

    var subtitle: String {
        switch self {
        case .auto:      return "四套预设按模板自动取色 · 该灰则灰 · 该彩则彩"
        case .mono:      return "纸灰炭黑 · 灰阶 ladder · 不引入任何彩色"
        case .porcelain: return "单色相蓝阶 · 明度即数值"
        case .palm:      return "类目绿阶 · 琥珀只给唯一主角"
        case .wire:      return "灰阶 + 单一荧光橙 · 每图一个主角"
        }
    }

    var englishName: String {
        switch self {
        case .auto:      return "AUTO"
        case .mono:      return "MONO"
        case .porcelain: return "PORCELAIN"
        case .palm:      return "PALM"
        case .wire:      return "WIRE"
        }
    }

    /// 预览色样（BG / TXT / DATA / DATA2 / FAINT / HERO）
    var swatches: [String] {
        switch self {
        case .auto:
            return ["#F0EFEB", "#1C1C1A", "#334EAC", "#43593B", "#8F8E88", "#F5572F"]
        case .mono:
            return ["#F0EFEB", "#1C1C1A", "#4A4944", "#6A6963", "#B0AFA9", "#1C1C1A"]
        case .porcelain:
            return ["#F7F2EB", "#081F5C", "#334EAC", "#7096D1", "#BAD6EB", "#081F5C"]
        case .palm:
            return ["#F0EFEB", "#58402E", "#43593B", "#77835A", "#ACAD79", "#D4A017"]
        case .wire:
            return ["#F0F0EE", "#1F1E1C", "#22211F", "#8F8E86", "#C0BFB7", "#F5572F"]
        }
    }
}

// MARK: - 模板语义（综合模式按模板取色）

/// Lieflat 色彩模板：决定"该用多色"还是"该用灰黑"
enum LieflatTemplate {
    /// 纯 chrome / 文本 / 列表：任何色彩体系下都保持中性
    case neutral
    /// 连续量 / 时间 / 热力 / 排名：单色相明度阶梯（综合 → 青瓷蓝）
    case ordinal
    /// 无序类目 / 构成 / 云图 / 分账：类目色阶（综合 → 椰林绿）
    case categorical
    /// 单一主角强调：如预算仪表弧、强调项（综合 → 编辑部红）
    case accent

    var autoSystem: LieflatColorSystem {
        switch self {
        case .neutral:     return .mono
        case .ordinal:     return .porcelain
        case .categorical: return .palm
        case .accent:      return .wire
        }
    }
}

// MARK: - 调色板（派生 token）

struct LieflatPalette {

    let system: LieflatColorSystem

    init(system: LieflatColorSystem) {
        // 综合模式的 chrome 底色/墨色回落灰黑；彩色图表通过 forTemplate 取对应预设
        self.system = system == .auto ? .mono : system
    }

    /// 当前激活的色彩体系
    static var current: LieflatPalette {
        LieflatPalette(system: LGAThemeStore.shared.lieflatSystem)
    }

    /// 按模板语义取色：显式选了单一预设时始终遵守该预设；综合模式按模板取对应体系
    static func forTemplate(_ template: LieflatTemplate) -> LieflatPalette {
        let selected = LGAThemeStore.shared.lieflatSystem
        return LieflatPalette(system: selected == .auto ? template.autoSystem : selected)
    }

    /// 综合模式是否启用（用于那些"显式预设给全页上色、综合模式保持灰黑"的判断）
    static var isAuto: Bool {
        LGAThemeStore.shared.lieflatSystem == .auto
    }

    // MARK: 底与墨

    var bgHex: String {
        switch system {
        case .mono, .auto:      return "#F0EFEB"
        case .porcelain: return "#F7F2EB"
        case .palm:      return "#F0EFEB"
        case .wire:      return "#F0F0EE"
        }
    }

    var inkHex: String {
        switch system {
        case .mono, .auto:      return "#1C1C1A"
        case .porcelain: return "#081F5C"
        case .palm:      return "#58402E"
        case .wire:      return "#1F1E1C"
        }
    }

    var bg: Color { Color(hex: bgHex) }
    var ink: Color { Color(hex: inkHex) }

    var inkSecondary: Color {
        system == .mono ? Color(hex: "#4A4944") : ink.opacity(0.74)
    }

    var inkTertiary: Color {
        system == .mono ? Color(hex: "#6A6963") : ink.opacity(0.56)
    }

    var inkFaint: Color {
        system == .mono ? Color(hex: "#8F8E88") : ink.opacity(0.38)
    }

    // MARK: 发丝线 / 表面

    var hairlineHex: String {
        switch system {
        case .mono, .auto:      return "#DEDDD6"
        case .porcelain: return "#D6DDE9"
        case .palm:      return "#D8D2C4"
        case .wire:      return "#D9D8D3"
        }
    }

    var hairline: Color { Color(hex: hairlineHex) }

    var hairlineStrong: Color {
        system == .mono ? Color(hex: "#C6C5BF") : ink.opacity(0.24)
    }

    /// 与纸面同底（Lieflat 规则：卡片不靠第二层底色，靠发丝线分卡）
    var card: Color { bg }

    /// 极克制的轻表面：仅用于输入框 / 分段轨道 / 图标底
    var chipFill: Color {
        switch system {
        case .mono, .auto:      return Color(hex: "#E7E5DF")
        case .porcelain: return Color(hex: "#EFEAE0")
        case .palm:      return Color(hex: "#E7E3D7")
        case .wire:      return Color(hex: "#E7E6E2")
        }
    }

    var chipFillStrong: Color {
        switch system {
        case .mono, .auto:      return Color(hex: "#DAD8D1")
        case .porcelain: return Color(hex: "#E3DDD1")
        case .palm:      return Color(hex: "#DCD6C8")
        case .wire:      return Color(hex: "#DDDCD7")
        }
    }

    var inverseFill: Color { ink }
    var onInverse: Color { bg }

    // MARK: 数据色 / 强调色

    var dataHex: String {
        switch system {
        case .mono, .auto:      return "#1C1C1A"
        case .porcelain: return "#334EAC"
        case .palm:      return "#43593B"
        case .wire:      return "#22211F"
        }
    }

    var data2Hex: String {
        switch system {
        case .mono, .auto:      return "#6A6963"
        case .porcelain: return "#7096D1"
        case .palm:      return "#77835A"
        case .wire:      return "#8F8E86"
        }
    }

    var faintHex: String {
        switch system {
        case .mono, .auto:      return "#B0AFA9"
        case .porcelain: return "#BAD6EB"
        case .palm:      return "#ACAD79"
        case .wire:      return "#C0BFB7"
        }
    }

    var heroHex: String {
        switch system {
        case .mono, .auto:      return "#1C1C1A"
        case .porcelain: return "#081F5C"
        case .palm:      return "#D4A017"
        case .wire:      return "#F5572F"
        }
    }

    var data: Color { Color(hex: dataHex) }
    var data2: Color { Color(hex: data2Hex) }
    var faint: Color { Color(hex: faintHex) }
    var hero: Color { Color(hex: heroHex) }

    /// 图标主色：chrome 用墨，彩色体系用主数据色（palm 用绿，wire 用炭黑）
    var glyph: Color {
        switch system {
        case .mono, .auto:      return ink
        case .porcelain: return Color(hex: "#081F5C")
        case .palm:      return data
        case .wire:      return ink
        }
    }

    /// 图标次级细节（Direction A 的 --hair）
    var glyphHair: Color {
        switch system {
        case .mono, .auto:      return Color(hex: "#B0AFA9")
        case .porcelain: return Color(hex: "#7096D1")
        case .palm:      return Color(hex: "#ACAD79")
        case .wire:      return Color(hex: "#8F8E86")
        }
    }

    /// 图表类目色阶（同色系明度阶梯，至少 4 级；wire 首段可给 hero）
    var ramp: [Color] {
        switch system {
        case .mono, .auto:
            return [Color(hex: "#1C1C1A"), Color(hex: "#4A4944"), Color(hex: "#6A6963"),
                    Color(hex: "#8F8E88"), Color(hex: "#B0AFA9")]
        case .porcelain:
            return [Color(hex: "#081F5C"), Color(hex: "#334EAC"), Color(hex: "#7096D1"),
                    Color(hex: "#BAD6EB")]
        case .palm:
            return [Color(hex: "#43593B"), Color(hex: "#77835A"), Color(hex: "#ACAD79"),
                    Color(hex: "#58402E")]
        case .wire:
            return [Color(hex: "#F5572F"), Color(hex: "#22211F"), Color(hex: "#8F8E86"),
                    Color(hex: "#C0BFB7")]
        }
    }

    func rampColor(_ index: Int) -> Color {
        let colors = ramp
        return colors[((index % colors.count) + colors.count) % colors.count]
    }

    /// 图表主角强调色：mono 即墨，其他用主色；wire 的 hero 只在一张图里出现一次
    var chartAccent: Color {
        switch system {
        case .mono, .auto:      return ink
        case .porcelain: return data
        case .palm:      return data
        case .wire:      return hero
        }
    }

    /// 正负金额在 Lieflat 下不靠红绿，靠正负号与字重（全部使用墨色）
    var amountPositive: Color { ink }
    var amountNegative: Color { ink }

    /// 半透明网格 / 辅助线
    func hairline(_ opacity: Double) -> Color { hairline.opacity(opacity) }
}

// MARK: - 字体 token

enum LieflatFont {
    /// 大标题 / 章节标题
    static func display(_ size: CGFloat = 30) -> Font { .system(size: size, weight: .bold) }
    static func title(_ size: CGFloat = 20) -> Font { .system(size: size, weight: .bold) }
    static func headline(_ size: CGFloat = 16) -> Font { .system(size: size, weight: .semibold) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .medium) }
    static func bodyRegular(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular) }
    static func small(_ size: CGFloat = 13) -> Font { .system(size: size, weight: .medium) }
    static func micro(_ size: CGFloat = 11) -> Font { .system(size: size, weight: .medium) }
    /// 小号全大写眉标（配合 tracking 使用）
    static func eyebrow(_ size: CGFloat = 10) -> Font { .system(size: size, weight: .semibold) }
    /// 等宽数字
    static func number(_ size: CGFloat = 14, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight).monospacedDigit()
    }
    /// 金额：最粗、等宽数字
    static func amount(_ size: CGFloat = 15, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight).monospacedDigit()
    }
    /// 数据轴 / 刻度标签（monospaced，像图表的坐标）
    static func tick(_ size: CGFloat = 10) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }
}

// MARK: - 动效 token

enum LieflatMotion {
    /// Lieflat 统一曲线：quarticOut（快进快停、不回弹）
    static let quarticOut = Animation.timingCurve(0.25, 1.0, 0.5, 1.0, duration: 0.55)

    static func quarticOut(duration: Double) -> Animation {
        .timingCurve(0.25, 1.0, 0.5, 1.0, duration: duration)
    }

    /// 整屏入场
    static func reveal(_ reduceMotion: Bool, delay: Double = 0, duration: Double = 0.75) -> Animation? {
        reduceMotion ? nil : quarticOut(duration: duration).delay(delay)
    }

    /// 点阵 / 列表 stagger：默认 12ms，上限防止长列表拖沓
    static func staggerDelay(_ index: Int, step: Double = 0.02, max: Int = 24) -> Double {
        Double(min(index, max)) * step
    }

    /// 条形 stagger：80–130ms
    static func barDelay(_ index: Int, step: Double = 0.14) -> Double {
        Double(index) * step
    }
}

// MARK: - Lieflat 卡片修饰器

extension View {
    /// Lieflat 卡片：纸灰同底 + 1px 发丝线 + 圆角 22 / 24，无阴影无渐变
    func _lieflatCard(cornerRadius: CGFloat = 22) -> some View {
        modifier(LieflatCardModifier(cornerRadius: cornerRadius))
    }
}

struct LieflatCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(LieflatPalette.current.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(LieflatPalette.current.hairline, lineWidth: 1)
            )
    }
}

// MARK: - 分段 / 小标签样式

struct LieflatTag: View {
    let title: String
    var filled: Bool = false

    var body: some View {
        let p = LieflatPalette.current
        Text(title)
            .font(LieflatFont.eyebrow(10))
            .tracking(0.6)
            .foregroundStyle(filled ? p.onInverse : p.inkSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule(style: .continuous)
                    .fill(filled ? p.inverseFill : Color.clear)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(filled ? Color.clear : p.hairlineStrong, lineWidth: 1)
            )
    }
}
