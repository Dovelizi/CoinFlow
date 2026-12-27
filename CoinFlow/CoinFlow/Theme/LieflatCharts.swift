// LieflatCharts.swift
//
// CoinFlow · Lieflat Mono 图表组件
//
// 规则来源：~/.claude/skills/lieflat-charts
// - 刻度环 / 发丝折线 / 砌砖柱 / 仪表弧 / 日历热力 / 排行刻度 / 迷你折线
// - 无渐变、无阴影、无发光；卡片靠 1px 发丝线分卡
// - 动效：quarticOut 缓入缓出、不弹跳；逐格 / 逐柱 stagger；每次滚动进入视口时重播，
//   离开视口时清空数据态；accessibilityReduceMotion 下全部直接呈现终态

import SwiftUI

// MARK: - 通用数据

enum LieflatNumber {
    static func integer(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "0"
    }

    static func amount(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 2
        return f.string(from: NSNumber(value: value)) ?? "0"
    }

    static func countUp(_ value: Double, decimals: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = decimals
        f.maximumFractionDigits = decimals
        f.usesGroupingSeparator = true
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: NSNumber(value: value)) ?? String(format: "%.\(decimals)f", value)
    }
}

struct LieflatChartSlice: Identifiable {
    let id: String
    let name: String
    let value: Double
    let color: Color
}

private extension Animation {
    static func lieflat(_ duration: Double, delay: Double = 0) -> Animation {
        LieflatMotion.quarticOut(duration: duration).delay(delay)
    }
}

// MARK: - 视口可见性（滚动进入才渲染 / 离开视口即卸下数据）

struct LieflatViewportFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if next.width > 0, next.height > 0 { value = next }
    }
}

struct LieflatCountUpFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if next.width > 0, next.height > 0 { value = next }
    }
}

struct LieflatViewportTriggerModifier<K: PreferenceKey>: ViewModifier where K.Value == CGRect {
    @Binding var isVisible: Bool
    let topInset: CGFloat
    let bottomInset: CGFloat

    func body(content: Content) -> some View {
        content
            .background(
                GeometryReader { proxy in
                    Color.clear.preference(key: K.self, value: proxy.frame(in: .global))
                }
            )
            .onPreferenceChange(K.self) { frame in
                let screen = UIScreen.main.bounds
                let top = screen.minY + topInset
                let bottom = screen.maxY - bottomInset
                let visible = frame.width > 0 && frame.height > 0
                    && frame.maxY > top
                    && frame.minY < bottom
                if visible != isVisible {
                    isVisible = visible
                }
            }
    }
}

extension View {
    func lieflatViewportTrigger(isVisible: Binding<Bool>,
                                topInset: CGFloat = 64,
                                bottomInset: CGFloat = 96) -> some View {
        modifier(LieflatViewportTriggerModifier<LieflatViewportFrameKey>(
            isVisible: isVisible, topInset: topInset, bottomInset: bottomInset))
    }

    func lieflatCountUpViewportTrigger(isVisible: Binding<Bool>) -> some View {
        modifier(LieflatViewportTriggerModifier<LieflatCountUpFrameKey>(
            isVisible: isVisible, topInset: 48, bottomInset: 64))
    }
}

// MARK: - 图表卡片外壳

struct LieflatChartCard<Content: View>: View {
    let eyebrow: String
    let title: String
    let trailing: String?
    let subtitle: String?
    let palette: LieflatPalette
    let content: Content

    init(eyebrow: String,
         title: String,
         trailing: String? = nil,
         subtitle: String? = nil,
         palette: LieflatPalette,
         @ViewBuilder content: () -> Content) {
        self.eyebrow = eyebrow
        self.title = title
        self.trailing = trailing
        self.subtitle = subtitle
        self.palette = palette
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(eyebrow)
                        .font(LieflatFont.eyebrow(9))
                        .tracking(1.2)
                        .foregroundStyle(palette.inkTertiary)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(title)
                            .font(LieflatFont.headline(16))
                            .foregroundStyle(palette.ink)
                        Spacer(minLength: 8)
                        if let trailing {
                            Text(trailing)
                                .font(LieflatFont.tick(9))
                                .foregroundStyle(palette.inkTertiary)
                        }
                    }
                    if let subtitle {
                        Text(subtitle)
                            .font(LieflatFont.small(12))
                            .foregroundStyle(palette.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 8)
            }
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }
}

struct LieflatChartLegend: View {
    let slices: [LieflatChartSlice]
    let palette: LieflatPalette

    var body: some View {
        HStack(spacing: 14) {
            ForEach(slices) { slice in
                HStack(spacing: 5) {
                    Circle()
                        .fill(slice.color)
                        .frame(width: 6, height: 6)
                    Text(slice.name)
                        .font(LieflatFont.small(11))
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                }
            }
        }
    }
}

// MARK: - 数字滚动（count-up）

struct LieflatCountUp: View {
    let value: Double
    let fontSize: CGFloat
    var weight: Font.Weight = .bold
    var color: Color
    var prefix: String = ""
    var suffix: String = ""
    var decimals: Int = 0
    var duration: Double = 1.4

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var progress: Double = 0

    var body: some View {
        ZStack {
            if isVisible {
                EmptyView()
                    .modifier(LieflatCountUpText(value: value,
                                                 progress: reduceMotion ? 1 : progress,
                                                 fontSize: fontSize,
                                                 weight: weight,
                                                 color: color,
                                                 prefix: prefix,
                                                 suffix: suffix,
                                                 decimals: decimals))
            } else {
                Text(prefix + LieflatNumber.countUp(value, decimals: decimals) + suffix)
                    .font(.system(size: fontSize, weight: weight).monospacedDigit())
                    .foregroundStyle(.clear)
                    .accessibilityHidden(true)
            }
        }
        .lieflatCountUpViewportTrigger(isVisible: $isVisible)
        .onChange(of: isVisible) { visible in
            if visible {
                run()
            } else {
                progress = 0
            }
        }
    }

    private func run() {
        guard !reduceMotion else {
            progress = 1
            return
        }
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) { progress = 0 }
        DispatchQueue.main.async {
            withAnimation(LieflatMotion.quarticOut(duration: duration)) { progress = 1 }
        }
    }
}

private struct LieflatCountUpText: AnimatableModifier {
    let value: Double
    var progress: Double
    let fontSize: CGFloat
    let weight: Font.Weight
    let color: Color
    let prefix: String
    let suffix: String
    let decimals: Int

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let clamped = max(0, min(1, progress))
        let current = value * clamped
        return Text(prefix + LieflatNumber.countUp(current, decimals: decimals) + suffix)
            .font(.system(size: fontSize, weight: weight).monospacedDigit())
            .foregroundStyle(color)
    }
}

// MARK: - 刻度环（tick donut）

struct LieflatTickRing: View {
    let slices: [LieflatChartSlice]
    let centerValue: String
    let centerLabel: String
    let palette: LieflatPalette

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var shown = false
    @State private var localToken = 0

    private let tickCount = 48
    private let size: CGFloat = 196

    private var total: Double {
        slices.reduce(0) { $0 + max(0, $1.value) }
    }

    private func color(for tick: Int) -> Color {
        guard total > 0 else { return palette.hairlineStrong }
        let fraction = (Double(tick) + 0.5) / Double(tickCount)
        var acc: Double = 0
        for slice in slices {
            acc += max(0, slice.value) / total
            if fraction <= acc { return slice.color }
        }
        return slices.last?.color ?? palette.data
    }

    var body: some View {
        ZStack {
            ForEach(0..<tickCount, id: \.self) { i in
                let angle = (Double(i) / Double(tickCount)) * 2 * Double.pi - Double.pi / 2
                let radius = size / 2 - 10
                let long = i % 4 == 0
                Capsule(style: .continuous)
                    .fill(isVisible ? color(for: i) : palette.hairlineStrong)
                    .frame(width: 2.4, height: long ? 13 : 9)
                    .rotationEffect(.degrees(angle * 180 / Double.pi + 90))
                    .position(x: size / 2 + CGFloat(cos(angle)) * radius,
                              y: size / 2 + CGFloat(sin(angle)) * radius)
                    .opacity(isVisible ? (shown ? 1 : 0.001) : 1)
                    .animation(reduceMotion || !isVisible ? nil
                               : .lieflat(0.38, delay: Double(i) * 0.012),
                               value: shown)
            }
            if isVisible {
                VStack(spacing: 3) {
                    Text(centerValue)
                        .font(LieflatFont.amount(28))
                        .foregroundStyle(palette.ink)
                    Text(centerLabel)
                        .font(LieflatFont.small(11))
                        .foregroundStyle(palette.inkSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(width: 110)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .lieflatViewportTrigger(isVisible: $isVisible)
        .onChange(of: isVisible) { visible in
            if visible {
                play()
            } else {
                shown = false
            }
        }
    }

    private func play() {
        if reduceMotion {
            shown = true
            return
        }
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) { shown = false }
        DispatchQueue.main.async { shown = true }
    }
}

// MARK: - 发丝折线（hairline trend）

struct LieflatTrendPoint: Identifiable {
    let id: Int
    let value: Double
}

struct LieflatTrendLine: View {
    let points: [LieflatTrendPoint]
    let xLabels: [String]
    let average: Double?
    let averageLabel: String?
    let palette: LieflatPalette
    var chartHeight: CGFloat = 150

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var shown = false
    @State private var trim: CGFloat = 0

    private var values: [Double] { points.map(\.value) }
    private let dotIndices = [0, 7, 14, 21, 29]

    private var minV: Double {
        let raw = values.min() ?? 0
        let avg = average ?? raw
        return Swift.min(raw, avg) * 0.94
    }
    private var maxV: Double {
        let raw = values.max() ?? 1
        let avg = average ?? raw
        return Swift.max(raw, avg) * 1.06 + 0.0001
    }

    private func point(_ index: Int, in size: CGSize) -> CGPoint {
        let x: CGFloat = values.count <= 1 ? size.width / 2
            : CGFloat(index) / CGFloat(values.count - 1) * size.width
        let norm = (values[index] - minV) / (maxV - minV)
        let y = size.height - CGFloat(norm) * size.height
        return CGPoint(x: x, y: y)
    }

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let size = geo.size
                let pts = values.indices.map { point($0, in: size) }
                ZStack {
                    if isVisible {
                        if let average, average > 0 {
                            let norm = (average - minV) / (maxV - minV)
                            let y = size.height - CGFloat(norm) * size.height
                            Path { p in
                                p.move(to: CGPoint(x: 0, y: y))
                                p.addLine(to: CGPoint(x: size.width, y: y))
                            }
                            .stroke(palette.inkFaint, style: StrokeStyle(lineWidth: 1, dash: [2, 4]))
                            if let averageLabel {
                                Text(averageLabel)
                                    .font(LieflatFont.tick(9))
                                    .foregroundStyle(palette.inkSecondary)
                                    .position(x: 46, y: max(10, y - 11))
                            }
                        }

                        LieflatSmoothLine(points: pts)
                            .trim(from: 0, to: trim)
                            .stroke(palette.chartAccent,
                                    style: StrokeStyle(lineWidth: 1.3, lineCap: .round, lineJoin: .round))

                        ForEach(Array(dotIndices.enumerated()), id: \.offset) { order, idx in
                            if idx < pts.count {
                                Circle()
                                    .fill(palette.chartAccent)
                                    .frame(width: 5, height: 5)
                                    .position(pts[idx])
                                    .opacity(shown ? 1 : 0.001)
                                    .animation(reduceMotion ? nil
                                               : .lieflat(0.4, delay: 0.95 + Double(order) * 0.09),
                                               value: shown)
                            }
                        }
                    } else {
                        Rectangle()
                            .fill(palette.hairline)
                            .frame(width: size.width, height: 1)
                            .position(x: size.width / 2, y: size.height / 2)
                    }
                }
            }
            .frame(height: chartHeight)

            HStack {
                ForEach(Array(xLabels.enumerated()), id: \.offset) { idx, label in
                    Text(label)
                        .font(LieflatFont.tick(9))
                        .foregroundStyle(palette.inkTertiary.opacity(isVisible ? 1 : 0.45))
                    if idx < xLabels.count - 1 { Spacer() }
                }
            }
        }
        .contentShape(Rectangle())
        .lieflatViewportTrigger(isVisible: $isVisible)
        .onChange(of: isVisible) { visible in
            if visible {
                play()
            } else {
                trim = 0
                shown = false
            }
        }
    }

    private func play() {
        if reduceMotion {
            fmtSet(trim: 1)
            return
        }
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) {
            trim = 0
            shown = false
        }
        DispatchQueue.main.async {
            shown = true
            withAnimation(LieflatMotion.quarticOut(duration: 1.6)) { trim = 1 }
        }
    }

    private func fmtSet(trim: CGFloat) {
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) {
            self.trim = trim
            self.shown = true
        }
    }
}

private struct LieflatSmoothLine: Shape {
    let points: [CGPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        guard points.count > 1 else {
            path.addLine(to: CGPoint(x: first.x + 0.1, y: first.y))
            return path
        }
        for i in 0..<(points.count - 1) {
            let p0 = i > 0 ? points[i - 1] : points[i]
            let p1 = points[i]
            let p2 = points[i + 1]
            let p3 = i + 2 < points.count ? points[i + 2] : points[i + 1]
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            path.addCurve(to: p2, control1: c1, control2: c2)
        }
        return path
    }
}

// MARK: - 砌砖柱（rung bars）

struct LieflatRungItem: Identifiable {
    let id: String
    let name: String
    let value: Double
}

struct LieflatRungBars: View {
    let items: [LieflatRungItem]
    let palette: LieflatPalette
    var valuePrefix: String = "¥"

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var shown = false

    private var maxValue: Double { max(items.map(\.value).max() ?? 1, 1) }

    /// 让最高柱落在 8~10 格，选 1 / 2 / 5 × 10^n 的整数单位
    private var unit: Double {
        let target = maxValue / 9
        let exp = floor(log10(target))
        let base = pow(10, exp)
        let candidates: [Double] = [1, 2, 5, 10]
        for c in candidates {
            let v = c * base
            if target <= v { return max(v, 1) }
        }
        return max(10 * base, 1)
    }

    private func color(_ index: Int) -> Color {
        switch index {
        case 0:  return palette.chartAccent
        case 1:  return palette.data2
        case 2:  return palette.faint
        default: return palette.inkTertiary
        }
    }

    var body: some View {
        let maxRungs = max(1, Int(ceil(maxValue / unit)))
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { col, item in
                    let rungs = max(1, Int(ceil(item.value / unit)))
                    VStack(spacing: 6) {
                        Text(isVisible ? valuePrefix + LieflatNumber.integer(item.value) : " ")
                            .font(LieflatFont.tick(9))
                            .foregroundStyle(palette.inkSecondary)
                            .opacity(isVisible ? (shown ? 1 : 0.001) : 1)
                            .animation(reduceMotion || !isVisible ? nil : .lieflat(0.4, delay: Double(col) * 0.14), value: shown)
                        Spacer(minLength: 0)
                        VStack(spacing: 3) {
                            ForEach(0..<maxRungs, id: \.self) { row in
                                Capsule(style: .continuous)
                                    .fill(isVisible && row < rungs ? color(col) : Color.clear)
                                    .frame(width: 26, height: 4)
                                    .opacity(isVisible && row < rungs ? (shown ? 1 : 0.001) : 0)
                                    .animation(reduceMotion || !isVisible ? nil
                                               : .lieflat(0.32, delay: Double(col) * 0.14 + Double(row) * 0.022),
                                               value: shown)
                            }
                        }
                        .frame(height: CGFloat(maxRungs) * 7, alignment: .bottom)
                        Text(isVisible ? item.name : " ")
                            .font(LieflatFont.small(11))
                            .foregroundStyle(palette.inkSecondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            HStack(spacing: 6) {
                Rectangle()
                    .fill(palette.hairlineStrong)
                    .frame(height: 1)
                Text(isVisible ? "1 格 = ¥\(LieflatNumber.integer(unit))" : " ")
                    .font(LieflatFont.tick(9))
                    .foregroundStyle(palette.inkTertiary)
            }
        }
        .contentShape(Rectangle())
        .lieflatViewportTrigger(isVisible: $isVisible)
        .onChange(of: isVisible) { visible in
            if visible {
                play()
            } else {
                shown = false
            }
        }
    }

    private func play() {
        if reduceMotion { shown = true; return }
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) { shown = false }
        DispatchQueue.main.async { shown = true }
    }
}

// MARK: - 预算仪表弧（gauge arc）

struct LieflatGaugeArc: View {
    let fraction: Double        // 0...1
    let valueText: String       // "62"
    let label: String           // "预算已用"
    let detail: String          // "¥4,624 / ¥7,460"
    let palette: LieflatPalette

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var shown = false

    private let tickCount = 44
    private let size: CGFloat = 196
    private let sweep: Double = 240
    private let start: Double = 150

    private var clamped: Double { max(0, min(1, fraction)) }

    var body: some View {
        ZStack {
            ForEach(0..<tickCount, id: \.self) { i in
                let t = Double(i) / Double(tickCount - 1)
                let angle = (start + sweep * t) * Double.pi / 180
                let radius = size / 2 - 12
                let active = t <= clamped
                Capsule(style: .continuous)
                    .fill(isVisible && active ? palette.chartAccent : palette.hairlineStrong)
                    .frame(width: 2.4, height: i % 4 == 0 ? 12 : 9)
                    .rotationEffect(.degrees(start + sweep * t + 90))
                    .position(x: size / 2 + CGFloat(cos(angle)) * radius,
                              y: size / 2 + CGFloat(sin(angle)) * radius)
                    .opacity(isVisible ? (active ? (shown ? 1 : 0.001) : 0.75) : 1)
                    .animation(reduceMotion || !isVisible ? nil
                               : .lieflat(0.38, delay: Double(i) * 0.012),
                               value: shown)
            }

            if isVisible {
                VStack(spacing: 3) {
                    LieflatCountUp(value: clamped * 100,
                                   fontSize: 30,
                                   weight: .bold,
                                   color: palette.ink,
                                   suffix: "%",
                                   duration: 1.4)
                    Text(label)
                        .font(LieflatFont.small(11))
                        .foregroundStyle(palette.inkSecondary)
                    Text(detail)
                        .font(LieflatFont.tick(9))
                        .foregroundStyle(palette.inkTertiary)
                }
                .frame(width: 116)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .lieflatViewportTrigger(isVisible: $isVisible)
        .onChange(of: isVisible) { visible in
            if visible {
                play()
            } else {
                shown = false
            }
        }
    }

    private func play() {
        if reduceMotion { shown = true; return }
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) { shown = false }
        DispatchQueue.main.async { shown = true }
    }
}

// MARK: - 日历热力（calendar heat）

struct LieflatHeatCell: Identifiable {
    let id: Int
    let value: Double
    let label: String
}

struct LieflatHeatGrid: View {
    let cells: [LieflatHeatCell]
    let palette: LieflatPalette

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var shown = false

    private var maxValue: Double { max(cells.map(\.value).max() ?? 1, 0.0001) }

    private func fill(for value: Double) -> Color {
        if value < 0 { return Color.clear }
        guard value > 0 else { return palette.chipFill }
        let ratio = value / maxValue
        if ratio < 0.25 { return palette.rampColor(3) }
        if ratio < 0.5  { return palette.rampColor(2) }
        if ratio < 0.75 { return palette.rampColor(1) }
        return palette.rampColor(0)
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 5), count: 7)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: columns, spacing: 5) {
                ForEach(Array(cells.enumerated()), id: \.element.id) { idx, cell in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(isVisible ? fill(for: cell.value) : palette.chipFill)
                        .aspectRatio(1, contentMode: .fit)
                        .opacity(isVisible ? (shown ? 1 : 0.001) : 1)
                        .animation(reduceMotion || !isVisible ? nil
                                   : .lieflat(0.32, delay: Double(idx) * 0.007),
                                   value: shown)
                        .accessibilityLabel(isVisible ? "\(cell.label) \(Int(cell.value)) 元" : "图表加载中")
                }
            }
            HStack(spacing: 6) {
                Text("少")
                    .font(LieflatFont.tick(9))
                    .foregroundStyle(palette.inkTertiary)
                ForEach(0..<4, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 2)
                        .fill([palette.chipFill, palette.rampColor(3), palette.rampColor(2), palette.rampColor(0)][i])
                        .frame(width: 10, height: 10)
                }
                Text("多")
                    .font(LieflatFont.tick(9))
                    .foregroundStyle(palette.inkTertiary)
            }
            .opacity(isVisible ? 1 : 0.35)
        }
        .contentShape(Rectangle())
        .lieflatViewportTrigger(isVisible: $isVisible)
        .onChange(of: isVisible) { visible in
            if visible {
                play()
            } else {
                shown = false
            }
        }
    }

    private func play() {
        if reduceMotion { shown = true; return }
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) { shown = false }
        DispatchQueue.main.async { shown = true }
    }
}

// MARK: - 排行刻度（rank ticks）

struct LieflatRankItem: Identifiable {
    let id: String
    let name: String
    let value: Double
}

struct LieflatRankTicks: View {
    let items: [LieflatRankItem]
    let palette: LieflatPalette

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var shown = false

    private let tickSlots = 20
    private var maxValue: Double { max(items.map(\.value).max() ?? 1, 0.0001) }

    var body: some View {
        VStack(spacing: 11) {
            ForEach(Array(items.enumerated()), id: \.element.id) { row, item in
                let filled = max(1, Int((item.value / maxValue * Double(tickSlots)).rounded()))
                HStack(spacing: 10) {
                    Text(isVisible ? item.name : " ")
                        .font(LieflatFont.small(12))
                        .foregroundStyle(palette.ink)
                        .lineLimit(1)
                        .frame(width: 62, alignment: .leading)
                    HStack(spacing: 2) {
                        ForEach(0..<tickSlots, id: \.self) { slot in
                            Capsule(style: .continuous)
                                .fill(isVisible && slot < filled ? palette.data : palette.hairlineStrong)
                                .frame(width: 2.4, height: 12)
                                .opacity(isVisible && slot < filled ? (shown ? 1 : 0.001) : 1)
                                .animation(reduceMotion || !isVisible ? nil
                                           : .lieflat(0.3, delay: Double(row) * 0.09 + Double(slot) * 0.012),
                                           value: shown)
                        }
                    }
                    Spacer(minLength: 4)
                    Text(isVisible ? "¥" + LieflatNumber.integer(item.value) : " ")
                        .font(LieflatFont.tick(10))
                        .foregroundStyle(palette.inkSecondary)
                }
            }
        }
        .contentShape(Rectangle())
        .lieflatViewportTrigger(isVisible: $isVisible)
        .onChange(of: isVisible) { visible in
            if visible {
                play()
            } else {
                shown = false
            }
        }
    }

    private func play() {
        if reduceMotion { shown = true; return }
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) { shown = false }
        DispatchQueue.main.async { shown = true }
    }
}

// MARK: - 迷你折线（metric tile sparkline）

struct LieflatSparkline: View {
    let values: [Double]
    let color: Color
    var height: CGFloat = 26

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var trim: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let pts = points(in: geo.size)
            if isVisible {
                LieflatSmoothLine(points: pts)
                    .trim(from: 0, to: trim)
                    .stroke(color, style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
            } else {
                Rectangle()
                    .fill(color.opacity(0.18))
                    .frame(width: geo.size.width, height: 1)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
        .frame(height: height)
        .lieflatViewportTrigger(isVisible: $isVisible)
        .onChange(of: isVisible) { visible in
            if visible {
                play()
            } else {
                trim = 0
            }
        }
    }

    private func points(in size: CGSize) -> [CGPoint] {
        guard !values.isEmpty else { return [] }
        let lo = values.min() ?? 0
        let hi = values.max() ?? 1
        let span = max(hi - lo, 0.0001)
        return values.enumerated().map { idx, v in
            let x = values.count <= 1 ? size.width / 2
                : CGFloat(idx) / CGFloat(values.count - 1) * size.width
            let y = size.height - CGFloat((v - lo) / span) * size.height
            return CGPoint(x: x, y: y)
        }
    }

    private func play() {
        if reduceMotion {
            trim = 1
            return
        }
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) { trim = 0 }
        DispatchQueue.main.async {
            withAnimation(LieflatMotion.quarticOut(duration: 1.3)) { trim = 1 }
        }
    }
}
