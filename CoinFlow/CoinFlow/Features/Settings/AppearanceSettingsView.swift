//  AppearanceSettingsView.swift
//  CoinFlow · 主题与颜色详情页
//
//  合并「外观主题切换」+「金额颜色切换」+「真实效果预览」。
//  入口：SettingsView → 主题与颜色 → push 进入本页。
//
//  结构：
//    1. 预览卡片（Home hero 月度净额 + 当日合计段头 + 3 笔流水小卡）
//       所有颜色通过 @EnvironmentObject AmountTintStore / @ObservedObject themeStore
//       响应式联动，切换 palette / 主题即刻生效。
//    2. 主题段：Dark Notion / Dark Liquid 两卡并排（复用 SettingsView 原样式）
//    3. 金额颜色段：5 套 palette 列表（单选圆点 + 当前色样预览）

import SwiftUI

struct AppearanceSettingsView: View {

    @EnvironmentObject private var amountTint: AmountTintStore
    @ObservedObject private var themeStore = LGAThemeStore.shared
    @Environment(\.dismiss) private var dismiss

    private var isLieflatTheme: Bool { themeStore.kind == .lieflat }

    var body: some View {
        ZStack {
            ThemedBackgroundLayer(kind: .settings)
            VStack(spacing: 0) {
                if isLieflatTheme {
                    lieflatHeader
                }
                ScrollView {
                    VStack(spacing: NotionTheme.space6) {
                        previewCard
                        themeSection
                        if isLieflatTheme {
                            lieflatColorSection
                        } else {
                            paletteSection
                        }
                    }
                    .padding(NotionTheme.space5)
                    .padding(.bottom, NotionTheme.space9)
                }
            }
        }
        .navigationTitle("主题与颜色")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isLieflatTheme)
        .toolbar(isLieflatTheme ? .hidden : .visible, for: .navigationBar)
        .hideTabBar()
        .animation(LieflatMotion.quarticOut, value: themeStore.kind)
        .animation(LieflatMotion.quarticOut, value: themeStore.lieflatSystem)
    }

    private var lieflatHeader: some View {
        let palette = LieflatPalette.current
        return HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                LieflatIcon(name: .chevron, size: 18)
                    .rotationEffect(.degrees(180))
                    .frame(width: 36, height: 36)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 1)
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("返回")

            Spacer()
            Text("主题与颜色")
                .font(LieflatFont.headline(18))
                .foregroundStyle(palette.ink)
            Spacer()

            Color.clear.frame(width: 36, height: 36)
        }
        .padding(.horizontal, 18)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }

    // MARK: - 预览卡片（Home hero + 当日合计 + 3 笔流水）

    private var previewCard: some View {
        let isLieflat = themeStore.kind == .lieflat
        let palette = LieflatPalette.current
        return VStack(alignment: .leading, spacing: 0) {
            // Home hero 月度净额
            VStack(spacing: 4) {
                Text("本月净增")
                    .font(isLieflat ? LieflatFont.eyebrow(10) : NotionFont.micro())
                    .tracking(isLieflat ? 1.2 : 0)
                    .foregroundStyle(Color.inkTertiary)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("¥")
                        .font(isLieflat
                              ? LieflatFont.amount(42 * AmountSymbolStyle.symbolScale, weight: .bold)
                              : .system(size: 42 * AmountSymbolStyle.symbolScale, weight: .bold, design: .rounded))
                        .foregroundStyle(amountTint.incomeColor)
                    Text("4,937")
                        .font(isLieflat
                              ? LieflatFont.amount(42, weight: .heavy)
                              : .system(size: 42, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(amountTint.incomeColor)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, NotionTheme.space5)

            // 极淡 divider
            Rectangle().fill(isLieflat ? palette.hairline : Color.divider).frame(height: 1)

            // 当日合计段头
            HStack {
                Text("今天 · 周日")
                    .font(isLieflat ? LieflatFont.headline(15) : NotionFont.h3())
                    .foregroundStyle(Color.inkPrimary)
                Spacer()
                Text("¥63")
                    .font(isLieflat ? LieflatFont.amount(13) : NotionFont.amount(size: 13))
                    .foregroundStyle(amountTint.expenseColor)
            }
            .padding(.horizontal, NotionTheme.space5)
            .padding(.vertical, NotionTheme.space4)

            // 3 笔流水行
            previewRow(icon: "dollarsign.circle.fill", lieflatIcon: .salary, iconColor: amountTint.incomeColor,
                       title: "工资代发", subtitle: "工资 · 微信",
                       amount: "¥5,000", amountColor: amountTint.incomeColor)
            rowDivider
            previewRow(icon: "car.fill", lieflatIcon: .transport, iconColor: Color(hex: "#007AFF"),
                       title: "滴滴打车", subtitle: "交通 · 微信",
                       amount: "¥38", amountColor: amountTint.expenseColor)
            rowDivider
            previewRow(icon: "cup.and.saucer.fill", lieflatIcon: .food, iconColor: Color(hex: "#D9730D"),
                       title: "瑞幸咖啡", subtitle: "餐饮 · 微信",
                       amount: "¥25", amountColor: amountTint.expenseColor)
        }
        .cardSurface(cornerRadius: 14)
    }

    @ViewBuilder
    private func previewRow(icon: String,
                            lieflatIcon: LieflatIconName,
                            iconColor: Color,
                            title: String,
                            subtitle: String,
                            amount: String,
                            amountColor: Color) -> some View {
        let isLieflat = themeStore.kind == .lieflat
        let palette = LieflatPalette.current
        HStack(spacing: NotionTheme.space4) {
            ZStack {
                if isLieflat {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1)
                    LieflatIcon(name: lieflatIcon, size: 18)
                } else {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(iconColor.opacity(0.15))
                    Image(systemName: icon)
                        .font(.system(size: 14))
                        .foregroundStyle(iconColor)
                }
            }
            .frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(isLieflat ? LieflatFont.body(15) : NotionFont.body())
                    .foregroundStyle(Color.inkPrimary)
                Text(subtitle)
                    .font(isLieflat ? LieflatFont.small(11) : NotionFont.micro())
                    .foregroundStyle(Color.inkTertiary)
            }
            Spacer()
            Text(amount)
                .font(isLieflat ? LieflatFont.amount(14) : NotionFont.amount(size: 14))
                .foregroundStyle(amountColor)
        }
        .padding(.horizontal, NotionTheme.space5)
        .padding(.vertical, NotionTheme.space3)
    }

    private var rowDivider: some View {
        let isLieflat = themeStore.kind == .lieflat
        return Rectangle()
            .fill(isLieflat ? LieflatPalette.current.hairline : Color.divider)
            .frame(height: isLieflat ? 1 : NotionTheme.borderWidth)
            .padding(.leading, NotionTheme.space5 + 32 + NotionTheme.space4)
    }

    // MARK: - 主题段

    private var themeSection: some View {
        SettingsSection(title: "外观", icon: "paintpalette", wrapInCard: false) {
            VStack(spacing: NotionTheme.space4) {
                themeCard(
                    kind: .notion,
                    title: "Dark Notion",
                    subtitle: "实色扁平·遵循 Notion 设计语言",
                    iconSystemName: "square.grid.2x2"
                )
                themeCard(
                    kind: .liquidGlass,
                    title: "Liquid Glass",
                    subtitle: "iOS 26 真·液态玻璃·跟随系统亮暗",
                    iconSystemName: "sparkles"
                )
                themeCard(
                    kind: .animalIsland,
                    title: "Animal Island",
                    subtitle: "动森风格·温暖大地色·游戏按键手感",
                    iconSystemName: "leaf.fill"
                )
                themeCard(
                    kind: .lieflat,
                    title: "Lieflat Mono",
                    subtitle: "纸灰炭黑·发丝线·四套色彩体系",
                    iconSystemName: "chart.bar.xaxis"
                )
            }
        }
    }

    @ViewBuilder
    private func themeCard(kind: AppTheme,
                           title: String,
                           subtitle: String,
                           iconSystemName: String) -> some View {
        let isSelected = themeStore.kind == kind
        let isAnimalTheme = themeStore.kind == .animalIsland
        let isLieflatTheme = themeStore.kind == .lieflat
        let palette = LieflatPalette.current
        let radius: CGFloat = isLieflatTheme ? 20 : 14

        Button {
            themeStore.setKind(kind, animated: true)
        } label: {
            HStack(spacing: NotionTheme.space5) {
                // 左侧图标
                ZStack {
                    if kind == .lieflat {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 1)
                        LieflatIcon(name: .brand, size: 22, color: isSelected ? palette.ink : palette.glyph)
                    } else {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(themeIconBackground(for: kind))
                        Image(systemName: iconSystemName)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(themeIconForeground(for: kind))
                    }
                }
                .frame(width: 40, height: 40)

                // 中间文本
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(isLieflatTheme
                              ? LieflatFont.headline(16)
                              : .custom("PingFangSC-Semibold", size: 16))
                        .foregroundStyle(isAnimalTheme ? Color.aiTextPrimary : Color.inkPrimary)
                    Text(subtitle)
                        .font(NotionFont.small())
                        .foregroundStyle(
                            isAnimalTheme ? Color.aiTextSecondary : Color.inkSecondary
                        )
                        .lineLimit(2)
                }

                Spacer(minLength: 0)

                // 右侧选中态
                if isSelected {
                    if isLieflatTheme {
                        LieflatTag(title: "ACTIVE", filled: true)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(isAnimalTheme ? AnimalIslandTheme.focusYellow : LGATheme.accentSelection)
                    }
                } else {
                    Image(systemName: "circle")
                        .font(.system(size: 22, weight: .regular))
                        .foregroundStyle(Color.inkTertiary)
                }
            }
            .padding(.horizontal, NotionTheme.space5)
            .padding(.vertical, NotionTheme.space5)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(isLieflatTheme
                          ? palette.card
                          : (isAnimalTheme
                             ? AnimalIslandTheme.bgContent
                             : (isSelected
                                ? LGATheme.accentSelection.opacity(0.08)
                                : Color.surfaceOverlay)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        isLieflatTheme
                            ? (isSelected ? palette.ink : palette.hairline)
                            : (isSelected ? (isAnimalTheme ? AnimalIslandTheme.focusYellow : LGATheme.accentSelection) : Color.border),
                        lineWidth: isLieflatTheme ? (isSelected ? 1.5 : 1) : (isSelected ? 1.0 : NotionTheme.borderWidth)
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressableSoft)
        .accessibilityLabel("\(title) 主题\(isSelected ? "，已选中" : "")")
    }

    /// 主题卡片左侧图标背景色
    private func themeIconBackground(for kind: AppTheme) -> Color {
        switch kind {
        case .notion:       return Color.accentBlue.opacity(0.12)
        case .liquidGlass:
            return Color(red: 0.36, green: 0.42, blue: 0.95).opacity(0.85)
        case .animalIsland: return AnimalIslandTheme.primaryColor.opacity(0.2)
        case .lieflat:      return LieflatPalette.current.chipFill
        }
    }

    /// 主题卡片左侧图标前景色
    private func themeIconForeground(for kind: AppTheme) -> Color {
        switch kind {
        case .notion:       return Color.accentBlue
        case .liquidGlass:  return Color.white
        case .animalIsland: return AnimalIslandTheme.primaryColor
        case .lieflat:      return LieflatPalette.current.glyph
        }
    }

    // MARK: - Lieflat 色彩体系段

    private var lieflatColorSection: some View {
        let palette = LieflatPalette.current
        return VStack(alignment: .leading, spacing: NotionTheme.space4) {
            HStack(alignment: .firstTextBaseline) {
                Text("色彩体系")
                    .font(LieflatFont.eyebrow(11))
                    .tracking(1.2)
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text("LIEFLAT · MONO / PORCELAIN / PALM / WIRE")
                    .font(LieflatFont.tick(9))
                    .tracking(0.5)
                    .foregroundStyle(palette.inkTertiary)
            }
            .padding(.horizontal, 2)

            VStack(spacing: NotionTheme.space4) {
                ForEach(LieflatColorSystem.allCases) { system in
                    lieflatSystemCard(system)
                }
            }
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    @ViewBuilder
    private func lieflatSystemCard(_ system: LieflatColorSystem) -> some View {
        let isSelected = themeStore.lieflatSystem == system
        let palette = LieflatPalette(system: system)
        Button {
            themeStore.setLieflatSystem(system, animated: true)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    // 主色样：纸面 + 主墨 + 数据色 + 强调
                    HStack(spacing: 4) {
                        ForEach(Array(system.swatches.enumerated()), id: \.offset) { _, hex in
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(Color(hex: hex))
                                .frame(width: 18, height: 28)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                        .strokeBorder(palette.hairline, lineWidth: 0.5)
                                )
                        }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(system.shortName)
                            .font(LieflatFont.headline(15))
                            .foregroundStyle(palette.ink)
                        Text(system.englishName)
                            .font(LieflatFont.tick(9))
                            .tracking(0.8)
                            .foregroundStyle(palette.inkTertiary)
                    }
                    Spacer(minLength: 0)
                    if isSelected {
                        LieflatTag(title: "ACTIVE", filled: true)
                    }
                }
                Text(system.subtitle)
                    .font(LieflatFont.small(12))
                    .foregroundStyle(palette.inkSecondary)
                    .multilineTextAlignment(.leading)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(palette.bg)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(isSelected ? palette.ink : palette.hairline,
                                  lineWidth: isSelected ? 1.5 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressableSoft)
        .accessibilityLabel("\(system.displayName) 色彩体系\(isSelected ? "，已选中" : "")")
    }

    // MARK: - 金额颜色段

    private var paletteSection: some View {
        SettingsSection(title: "金额颜色", icon: "paintpalette.fill") {
            VStack(spacing: 0) {
                ForEach(Array(AmountPalette.allCases.enumerated()), id: \.element.id) { idx, palette in
                    paletteRow(palette: palette, isSelected: amountTint.palette == palette)
                    if idx < AmountPalette.allCases.count - 1 {
                        Rectangle().fill(Color.divider)
                            .frame(height: NotionTheme.borderWidth)
                            .padding(.leading, NotionTheme.space5 + 48 + NotionTheme.space4)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func paletteRow(palette: AmountPalette, isSelected: Bool) -> some View {
        let income = Color(hex: palette.incomeHex)
        let expense = Color(hex: palette.expenseHex)
        Button {
            amountTint.setPalette(palette)
        } label: {
            HStack(spacing: NotionTheme.space4) {
                // 左：两色预览片
                HStack(spacing: 4) {
                    Circle().fill(income).frame(width: 16, height: 16)
                    Circle().fill(expense).frame(width: 16, height: 16)
                }
                .padding(.horizontal, 8)
                .frame(width: 48, alignment: .leading)

                // 中：名称 + 副标题
                VStack(alignment: .leading, spacing: 2) {
                    Text(palette.displayName)
                        .font(NotionFont.body())
                        .foregroundStyle(Color.inkPrimary)
                    Text(palette.subtitle)
                        .font(NotionFont.micro())
                        .foregroundStyle(Color.inkTertiary)
                }

                Spacer()

                // 右：选中态图标
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(income)
                        .frame(width: 24)
                } else {
                    Color.clear.frame(width: 24)
                }
            }
            .padding(.horizontal, NotionTheme.space5)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressableSoft)
        .accessibilityLabel("\(palette.displayName)，\(palette.subtitle)\(isSelected ? "，已选中" : "")")
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        AppearanceSettingsView()
    }
    .environmentObject(AmountTintStore.shared)
    .preferredColorScheme(.dark)
}
#endif
