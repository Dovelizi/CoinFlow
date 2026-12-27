//  IconPickerView.swift
//  CoinFlow · 分类图标选择面板（可复用组件）
//
//  使用：
//   IconPickerView(
//       selected: $selectedIcon,         // String binding（SF Symbol systemName）
//       tintColorHex: selectedColor,     // 选中态高亮色
//       initialGroup: nil                // 首次显示哪个 chip；nil = "全部"
//   )
//
//  布局：
//   ┌──────────────────────────────────┐
//   │ 🔍 [ 搜索 ]                       │
//   ├──────────────────────────────────┤
//   │ [全部] [餐饮] [交通] [购物] …    │  ← 横滑 chip 行
//   ├──────────────────────────────────┤
//   │ 餐饮                              │  ← 仅"全部"模式下显示分组小标题
//   │ ┌──┬──┬──┬──┬──┬──┐              │
//   │ │🍴│☕│🍔│🍷│🥗│🍰│              │  ← 6 列网格
//   │ └──┴──┴──┴──┴──┴──┘              │
//   │ 交通                              │
//   │ ┌──┬──┬──┬──┬──┬──┐              │
//   │ │🚗│🚌│🚇│🚲│✈️│⛽│              │
//   │ └──┴──┴──┴──┴──┴──┘              │
//   └──────────────────────────────────┘
//
//  搜索态：
//   - 用户输入 query → 走 CategoryIconLibrary.search
//   - 命中结果按一个网格平铺，分组 chip 行此时仍可见（点击切回浏览态）
//   - 0 命中 → 显示空态文案

import SwiftUI

struct IconPickerView: View {

    @Binding var selected: String
    /// 选中态高亮色（与外层 Color Picker 联动；十六进制 e.g. "#6B95D0"）
    let tintColorHex: String

    @State private var query: String = ""
    @State private var selectedGroup: String = "全部"
    @FocusState private var searchFocused: Bool
    @ObservedObject private var themeStore = LGAThemeStore.shared

    private var isLieflat: Bool { LGAThemeRuntime.isLieflat }

    private let columns: [GridItem] = Array(repeating: GridItem(.flexible(), spacing: 8), count: 6)

    var body: some View {
        let p = LieflatPalette.current
        return VStack(alignment: .leading, spacing: 12) {
            searchBar
            chipRow
            ScrollView(showsIndicators: false) {
                if let hits = CategoryIconLibrary.search(query) {
                    // 搜索态
                    if hits.isEmpty {
                        emptyState
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("找到 \(hits.count) 个图标")
                                .font(isLieflat ? LieflatFont.eyebrow(9.5) : NotionFont.micro())
                                .tracking(isLieflat ? 1.1 : 0)
                                .foregroundStyle(isLieflat ? p.inkTertiary : Color.inkTertiary)
                                .padding(.top, 4)
                            grid(icons: hits)
                        }
                    }
                } else if selectedGroup == "全部" {
                    // 浏览态 + 全部：按分组依次铺
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(CategoryIconLibrary.groups) { group in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(group.title)
                                    .font(isLieflat ? LieflatFont.eyebrow(9.5) : NotionFont.micro())
                                    .tracking(isLieflat ? 1.1 : 0)
                                    .foregroundStyle(isLieflat ? p.inkTertiary : Color.inkTertiary)
                                grid(icons: group.icons)
                            }
                        }
                    }
                } else {
                    // 浏览态 + 单组：只铺该组
                    let group = CategoryIconLibrary.groups.first { $0.title == selectedGroup }
                    if let g = group {
                        grid(icons: g.icons)
                            .padding(.top, 4)
                    }
                }
            }
        }
    }

    // MARK: - 搜索栏

    private var searchBar: some View {
        let p = LieflatPalette.current
        return HStack(spacing: 8) {
            if isLieflat {
                LieflatIcon(name: .search, size: 15, color: p.inkTertiary, hairColor: p.inkFaint)
            } else {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.inkTertiary)
            }
            TextField("搜索图标 / 输入「咖啡」「打车」", text: $query)
                .font(isLieflat ? LieflatFont.bodyRegular(14) : NotionFont.body())
                .foregroundStyle(isLieflat ? p.ink : Color.inkPrimary)
                .focused($searchFocused)
                .submitLabel(.done)
                .onSubmit { searchFocused = false }
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            if !query.isEmpty {
                Button {
                    query = ""
                    searchFocused = true
                } label: {
                    if isLieflat {
                        Text("清除")
                            .font(LieflatFont.micro(10))
                            .foregroundStyle(p.inkSecondary)
                    } else {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.inkTertiary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("清空搜索")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, isLieflat ? 10 : 9)
        .background {
            if isLieflat {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(p.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(p.hairline, lineWidth: 1)
                    )
            } else {
                RoundedRectangle(cornerRadius: NotionTheme.radiusLG)
                    .fill(Color.hoverBg.opacity(0.5))
            }
        }
    }

    // MARK: - 分组 chip

    private var chipRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                chip(title: "全部", isFirst: true)
                ForEach(CategoryIconLibrary.groups) { g in
                    chip(title: g.title)
                }
            }
            .padding(.horizontal, 1)   // 避免 stroke 被裁
        }
    }

    @ViewBuilder
    private func chip(title: String, isFirst: Bool = false) -> some View {
        let active = (selectedGroup == title) && query.isEmpty
        let p = LieflatPalette.current
        if isLieflat {
            Button {
                Haptics.select()
                withAnimation(LieflatMotion.quarticOut(duration: 0.35)) {
                    selectedGroup = title
                    if !query.isEmpty { query = "" }
                }
            } label: {
                Text(title)
                    .font(active ? LieflatFont.headline(12) : LieflatFont.small(12))
                    .foregroundStyle(active ? p.bg : p.inkSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(active ? p.ink : p.card)
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(active ? Color.clear : p.hairline, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("分类 \(title)")
            .accessibilityAddTraits(active ? .isSelected : [])
        } else {
            Button {
                withAnimation(Motion.smooth) {
                    selectedGroup = title
                    if !query.isEmpty {
                        query = ""    // 切 chip 自动清空搜索
                    }
                }
            } label: {
                Text(title)
                    .font(.custom("PingFangSC-Regular", size: 12))
                    .foregroundStyle(active ? Color.inkPrimary : Color.inkSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(active ? Color(hex: tintColorHex).opacity(0.18) : Color.hoverBg.opacity(0.5))
                    )
                    .overlay(
                        Capsule()
                            .stroke(active ? Color(hex: tintColorHex) : Color.clear, lineWidth: 1)
                    )
            }
            .buttonStyle(.pressableSoft)
            .accessibilityLabel("分类 \(title)")
            .accessibilityAddTraits(active ? .isSelected : [])
        }
    }

    // MARK: - 网格

    private func grid(icons: [CategoryIcon]) -> some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(icons) { ic in
                cell(ic)
            }
        }
    }

    @ViewBuilder
    private func cell(_ ic: CategoryIcon) -> some View {
        let active = selected == ic.systemName
        if isLieflat {
            let p = LieflatPalette.current
            Button {
                selected = ic.systemName
                Haptics.select()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(active ? p.ink : p.card)
                    Image(systemName: ic.systemName)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(active ? p.bg : p.inkSecondary)
                        .symbolRenderingMode(.monochrome)
                }
                .frame(height: 44)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(active ? Color.clear : p.hairline, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("图标 \(ic.aliases.first ?? ic.systemName)")
            .accessibilityAddTraits(active ? .isSelected : [])
        } else {
            let tint = Color(hex: tintColorHex)
            Button {
                selected = ic.systemName
                Haptics.select()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: NotionTheme.radiusMD)
                        .fill(active ? tint.opacity(0.18) : Color.hoverBg.opacity(0.5))
                    Image(systemName: ic.systemName)
                        .font(.system(size: 17))
                        .foregroundStyle(active ? tint : Color.inkSecondary)
                        .symbolRenderingMode(.monochrome)
                }
                .frame(height: 44)
                .overlay(
                    RoundedRectangle(cornerRadius: NotionTheme.radiusMD)
                        .stroke(active ? tint : Color.clear, lineWidth: 1.5)
                )
            }
            .buttonStyle(.pressableSoft)
            .accessibilityLabel("图标 \(ic.aliases.first ?? ic.systemName)")
            .accessibilityAddTraits(active ? .isSelected : [])
        }
    }

    // MARK: - 空态

    @ViewBuilder
    private var emptyState: some View {
        let p = LieflatPalette.current
        if isLieflat {
            VStack(spacing: 8) {
                LieflatIcon(name: .search, size: 32, color: p.inkTertiary, hairColor: p.inkFaint)
                Text("没有匹配「\(query)」的图标")
                    .font(LieflatFont.small(13))
                    .foregroundStyle(p.inkSecondary)
                Text("试试搜「咖啡」「打车」「健身」")
                    .font(LieflatFont.micro(10))
                    .foregroundStyle(p.inkTertiary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 36)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 28))
                    .foregroundStyle(Color.inkTertiary)
                Text("没有匹配「\(query)」的图标")
                    .font(NotionFont.body())
                    .foregroundStyle(Color.inkSecondary)
                Text("试试搜「咖啡」「打车」「健身」")
                    .font(NotionFont.micro())
                    .foregroundStyle(Color.inkTertiary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 36)
        }
    }
}
