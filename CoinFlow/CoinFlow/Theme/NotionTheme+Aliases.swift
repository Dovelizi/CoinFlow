// NotionTheme+Aliases.swift
//
// 桥接层：把 gen_tokens.py 生成的 snake_case 名字暴露为 camelCase，
// 让 RecordsListView.swift 能直接使用「Color.inkPrimary」这种符合 Swift 命名规范的写法。
//
// 这里有意不修改 NotionTheme.swift（脚本生成物，禁止手改）。
// 后续 gen_tokens.py 的 swiftui emitter 修复 camelCase 后，本文件可整体删除。
//
// Theme bridging (Animal Island): 当用户选择 Animal Island 主题时，
// 所有 ink/hover/surface token 自动切换为动森暖色调，无需逐文件修改。

import SwiftUI

// MARK: - Color aliases (snake → camel) · 主题感知桥接

extension Color {
    // MARK: Canvas / 根背景
    static var canvasBG: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.bgCanvas }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.bg }
        return .canvas_bg
    }
    static var sidebarBG: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.bgSecondary }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.chipFill }
        return .sidebar_bg
    }
    static var surfaceOverlay: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.bgContent }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.card }
        return .surface_overlay
    }

    // MARK: 文字色
    static var inkPrimary: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.textPrimary }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.ink }
        return .text_primary
    }
    static var inkSecondary: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.textSecondary }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.inkSecondary }
        return .text_secondary
    }
    static var inkTertiary: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.textMuted }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.inkTertiary }
        return .text_tertiary
    }
    static var inkDisabled: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.textDisabled }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.inkFaint }
        return .text_disabled
    }

    // MARK: 表面 / 悬浮色
    static var hoverBg: Color {
        // AI 用 bgSecondary 暖黄褐 85% 不透明，让 chip/按钮底色与暖调渐变融合
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.bgSecondary.opacity(0.85) }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.chipFill }
        return .hover_bg
    }
    static var hoverBgStrong: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.borderColor.opacity(0.35) }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.chipFillStrong }
        return .hover_bg_strong
    }
    static var selectedBg: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.primaryBg }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.chipFill }
        return .selected_bg
    }

    // `.divider` / `.border` — 保持 Notion 原义（AI 主题下自然降级，border 对比度足够）
    static var accentBlue: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.primaryColor }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.data }
        return .accent_blue
    }
    static var accentBlueBG: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.primaryBg }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.data.opacity(0.12) }
        return .accent_blue_bg
    }
    static var textCode: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.textSecondary }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.inkSecondary }
        return .text_code
    }
    static var bgCodeInline: Color {
        if LGAThemeRuntime.isAnimalIsland { return AnimalIslandTheme.bgSecondary.opacity(0.7) }
        if LGAThemeRuntime.isLieflat { return LieflatPalette.current.chipFill }
        return .bg_code_inline
    }

    // MARK: - 语义状态色（M6+ 设计严格对照引入）
    // 与 SymbolColor.swift 中现有 hex 字面量保持值一致，作为 token 化迁移目标。
    static let dangerRed:       Color = Color(hex: "#DF5452")
    static let statusSuccess:   Color = Color(hex: "#448361")
    static let statusWarning:   Color = Color(hex: "#CA9849")
    static let statusError:     Color = Color(hex: "#D44C47")

    // MARK: - 设计稿专用 accent 扩展（CaptureConfirm engine banner 三色区分）
    static let accentPurple:    Color = Color(hex: "#7C5BC2")
    static let accentGold:      Color = Color(hex: "#CA9849")
}

// MARK: - NotionTheme layout aliases

extension NotionTheme {
    static let editorMaxWidth:        CGFloat = NotionTheme.editor_max_width
    static let sidebarWidth:          CGFloat = NotionTheme.sidebar_width
    static let sidebarWidthCollapsed: CGFloat = NotionTheme.sidebar_width_collapsed
    static let topbarHeight:          CGFloat = NotionTheme.topbar_height
    static let blockGutter:           CGFloat = NotionTheme.block_gutter

    /// Page icon size token (SKILL 中是 28pt; gen_tokens.py 当前未导出 icon scale，先在此手填)
    static let iconPage: CGFloat = 28

    /// Hairline / border stroke 宽度 token。
    /// Notion: 0.5pt hairline；Animal Island: 2pt 游戏边框（SKILL §1 边框节）。
    static var borderWidth: CGFloat {
        switch LGAThemeStore.shared.kind {
        case .animalIsland: return 2
        case .lieflat:      return 0.75
        default:            return 0.5
        }
    }

    /// 业务卡片圆角 token（KPI 卡 / 入口卡 / 字段组卡 / 缩略图卡）。
    /// gen_tokens.py 当前 radiusLG=6 / radiusXL=8 偏小，业务侧需 12pt / 14pt。
    static var radiusCard: CGFloat {
        LGAThemeStore.shared.kind == .lieflat ? 22 : 12
    }
    static var radiusCardLG: CGFloat {
        LGAThemeStore.shared.kind == .lieflat ? 24 : 14
    }
}
