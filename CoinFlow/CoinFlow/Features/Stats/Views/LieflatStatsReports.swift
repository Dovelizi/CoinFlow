//  LieflatStatsReports.swift
//  CoinFlow · Lieflat Mono · "更多分析"统计子页
//
//  全部遵循 lieflat-charts 的 Lieflat Mono 规则：
//  - 纸灰同底、1px 发丝线分卡、无阴影无渐变
//  - 图表不画轴网格，刻度 / 数值是图表本体，圆头笔画
//  - 动效统一 quarticOut，条 / 列 stagger 80–130ms，点按重播
//  - 取色走 LieflatTemplate：显式预设全页上色；综合模式按图表语义取色
//    （时间 / 热力 / 排名 → 青瓷蓝，构成 / 类目 → 椰林绿，主角 → 编辑部红）

import SwiftUI

// MARK: - 通用组件

/// 子页刊头：返回 + 眉标 / 标题 / 副标 + 可选右侧操作。
private struct LFReportHeader: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    var trailing: AnyView? = nil

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let p = LieflatPalette.current
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    LieflatIcon(name: .chevron, size: 16, color: p.ink)
                        .rotationEffect(.degrees(180))
                        .frame(width: 38, height: 38)
                        .overlay(
                            Circle().strokeBorder(p.hairline, lineWidth: 1)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("返回")
                Spacer()
                if let trailing { trailing }
            }
            Text(eyebrow)
                .font(LieflatFont.eyebrow(10))
                .tracking(1.3)
                .foregroundStyle(p.inkTertiary)
            Text(title)
                .font(LieflatFont.display(28))
                .foregroundStyle(p.ink)
            Text(subtitle)
                .font(LieflatFont.small(12))
                .foregroundStyle(p.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.top, 6)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(p.hairline)
                .frame(height: 1)
                .padding(.horizontal, 18)
        }
    }
}

/// 统一空态。
private struct LFReportEmpty: View {
    let title: String
    let subtitle: String

    var body: some View {
        let p = LieflatPalette.current
        VStack(spacing: 10) {
            LieflatIcon(name: .stats, size: 34, color: p.inkTertiary, hairColor: p.inkFaint, slotColor: p.bg)
            Text(title)
                .font(LieflatFont.headline(16))
                .foregroundStyle(p.ink)
            Text(subtitle)
                .font(LieflatFont.small(12))
                .foregroundStyle(p.inkSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 46)
        .padding(.horizontal, 18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(p.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(p.hairline, lineWidth: 1)
        )
    }
}

/// 三 / 四栏指标条。
private struct LFMetricItem: Identifiable {
    let id: String
    let label: String
    let value: String
    var note: String? = nil
    var tone: Color? = nil
}

private struct LFMetricStrip: View {
    let items: [LFMetricItem]
    let palette: LieflatPalette

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { idx, item in
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.label)
                        .font(LieflatFont.micro(10))
                        .tracking(0.6)
                        .foregroundStyle(palette.inkTertiary)
                    Text(item.value)
                        .font(LieflatFont.number(16))
                        .foregroundStyle(item.tone ?? palette.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                    if let note = item.note {
                        Text(note)
                            .font(LieflatFont.micro(10))
                            .foregroundStyle(palette.inkTertiary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if idx < items.count - 1 {
                    Rectangle()
                        .fill(palette.hairline)
                        .frame(width: 1, height: 34)
                        .padding(.horizontal, 10)
                }
            }
        }
    }
}

// MARK: - 图表原语（自绘，遵循 Lieflat 视觉）

/// 归一化折线 Shape；配合 trim 做描线动效。
private struct LFLineShape: Shape {
    let points: [CGPoint]
    let closed: Bool

    init(points: [CGPoint], closed: Bool = false) {
        self.points = points
        self.closed = closed
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard !points.isEmpty else { return path }
        func pt(_ p: CGPoint) -> CGPoint {
            CGPoint(x: rect.minX + p.x * rect.width, y: rect.minY + p.y * rect.height)
        }
        path.move(to: pt(points[0]))
        for p in points.dropFirst() {
            path.addLine(to: pt(p))
        }
        if closed { path.closeSubpath() }
        return path
    }
}

/// 双系列发丝折线：支出实线（主角色）/ 收入虚线（次级色）。
private struct LFLinePlot: View {
    let income: [Double]
    let expense: [Double]
    let palette: LieflatPalette
    let height: CGFloat
    let replay: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: CGFloat = 0
    @State private var token = 0

    private var maxValue: Double {
        max(max(income.max() ?? 0, expense.max() ?? 0), 1)
    }

    private func normalized(_ values: [Double]) -> [CGPoint] {
        guard !values.isEmpty else { return [] }
        let denom = max(values.count - 1, 1)
        return values.enumerated().map { idx, v in
            CGPoint(x: CGFloat(idx) / CGFloat(denom),
                    y: 1 - CGFloat(max(v, 0) / maxValue))
        }
    }

    private var incomePts: [CGPoint] { normalized(income) }
    private var expensePts: [CGPoint] { normalized(expense) }

    var body: some View {
        let incomeShape = incomePts
        let expenseShape = expensePts
        let ticks: [(id: Int, y: CGFloat)] = [0, 1, 2].map {
            ($0, CGFloat($0) / 2)
        }
        return GeometryReader { geo in
            ZStack {
                // 三条发丝参考线
                ForEach(ticks, id: \.id) { tick in
                    Rectangle()
                        .fill(palette.hairline)
                        .frame(width: geo.size.width, height: 1)
                        .position(x: geo.size.width / 2, y: geo.size.height * tick.y)
                }
                LFLineShape(points: incomeShape)
                    .trim(from: 0, to: progress)
                    .stroke(palette.data2,
                            style: StrokeStyle(lineWidth: 1.4, lineCap: .round,
                                               lineJoin: .round, dash: [4, 3]))
                LFLineShape(points: expenseShape)
                    .trim(from: 0, to: progress)
                    .stroke(palette.chartAccent,
                            style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                if let last = expenseShape.last {
                    Circle()
                        .fill(palette.chartAccent)
                        .frame(width: 6, height: 6)
                        .position(x: last.x * geo.size.width,
                                  y: last.y * geo.size.height)
                        .opacity(progress > 0.92 ? 1 : 0)
                        .animation(LieflatMotion.quarticOut(duration: 0.25), value: progress)
                }
                if let last = incomeShape.last {
                    Circle()
                        .fill(palette.data2)
                        .frame(width: 5, height: 5)
                        .position(x: last.x * geo.size.width,
                                  y: last.y * geo.size.height)
                        .opacity(progress > 0.92 ? 1 : 0)
                        .animation(LieflatMotion.quarticOut(duration: 0.25), value: progress)
                }
            }
        }
        .frame(height: height)
        .contentShape(Rectangle())
        .onTapGesture { token += 1 }
        .onAppear { run() }
        .onChange(of: replay) { _ in run() }
        .onChange(of: token) { _ in run() }
        .accessibilityLabel("收支趋势折线图")
    }

    private func run() {
        guard !reduceMotion else {
            progress = 1
            return
        }
        progress = 0
        DispatchQueue.main.async {
            withAnimation(LieflatMotion.quarticOut(duration: 0.9)) {
                progress = 1
            }
        }
    }
}

/// 单柱数据项。
private struct LFColumnDatum: Identifiable {
    let id: String
    let label: String
    let value: Double
    let tint: Color
    var peakLabel: String? = nil
}

/// 竖向短柱列：逐列自底向上生长（80–130ms stagger 范围取 25ms/列）。
private struct LFColumnsPlot: View {
    let data: [LFColumnDatum]
    let palette: LieflatPalette
    let chartHeight: CGFloat
    let labelStride: Int
    let replay: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    @State private var token = 0

    private var maxValue: Double {
        max(data.map(\.value).max() ?? 0, 1)
    }

    private func showLabel(_ idx: Int) -> Bool {
        labelStride <= 1 || idx % labelStride == 0 || idx == data.count - 1
    }

    var body: some View {
        let maxV = maxValue
        let stride = labelStride
        VStack(spacing: 6) {
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(data.enumerated()), id: \.element.id) { idx, item in
                    VStack(spacing: 4) {
                        ZStack(alignment: .bottom) {
                            if let peak = item.peakLabel {
                                Text(peak)
                                    .font(LieflatFont.tick(8))
                                    .foregroundStyle(palette.inkSecondary)
                                    .lineLimit(1)
                                    .position(x: 14, y: 6)
                            }
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(item.tint)
                                .frame(height: max(2, chartHeight * CGFloat(item.value / maxV)))
                                .opacity(item.value > 0 ? 1 : 0.28)
                                .scaleEffect(y: shown ? 1 : 0.001, anchor: .bottom)
                                .animation(
                                    reduceMotion ? nil :
                                        LieflatMotion.quarticOut(duration: 0.7)
                                            .delay(Double(min(idx, 24)) * 0.03),
                                    value: shown
                                )
                        }
                        .frame(height: chartHeight, alignment: .bottom)
                        Text(showLabel(idx) ? item.label : " ")
                            .font(LieflatFont.tick(8))
                            .foregroundStyle(palette.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { token += 1 }
        .onAppear { run() }
        .onChange(of: replay) { _ in run() }
        .onChange(of: token) { _ in run() }
    }

    private func run() {
        guard !reduceMotion else {
            shown = true
            return
        }
        shown = false
        DispatchQueue.main.async {
            withAnimation(LieflatMotion.quarticOut(duration: 0.7)) {
                shown = true
            }
        }
    }
}

/// 双柱数据项（年度对比：支出 / 收入）。
private struct LFPairedDatum: Identifiable {
    let id: String
    let label: String
    let income: Double
    let expense: Double
}

private struct LFPairedColumnsPlot: View {
    let data: [LFPairedDatum]
    let incomeTint: Color
    let expenseTint: Color
    let palette: LieflatPalette
    let chartHeight: CGFloat
    let replay: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    @State private var token = 0

    private var maxValue: Double {
        max(max(data.map(\.income).max() ?? 0, data.map(\.expense).max() ?? 0), 1)
    }

    var body: some View {
        let maxV = maxValue
        VStack(spacing: 6) {
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(data.enumerated()), id: \.element.id) { idx, item in
                    VStack(spacing: 4) {
                        HStack(alignment: .bottom, spacing: 3) {
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(incomeTint)
                                .frame(height: max(2, chartHeight * CGFloat(item.income / maxV)))
                                .scaleEffect(y: shown ? 1 : 0.001, anchor: .bottom)
                                .animation(
                                    reduceMotion ? nil :
                                        LieflatMotion.quarticOut(duration: 0.7)
                                            .delay(Double(min(idx, 24)) * 0.04),
                                    value: shown
                                )
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(expenseTint)
                                .frame(height: max(2, chartHeight * CGFloat(item.expense / maxV)))
                                .scaleEffect(y: shown ? 1 : 0.001, anchor: .bottom)
                                .animation(
                                    reduceMotion ? nil :
                                        LieflatMotion.quarticOut(duration: 0.7)
                                            .delay(Double(min(idx, 24)) * 0.04 + 0.04),
                                    value: shown
                                )
                        }
                        .frame(height: chartHeight, alignment: .bottom)
                        Text(item.label)
                            .font(LieflatFont.tick(8))
                            .foregroundStyle(palette.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { token += 1 }
        .onAppear { run() }
        .onChange(of: replay) { _ in run() }
        .onChange(of: token) { _ in run() }
    }

    private func run() {
        guard !reduceMotion else {
            shown = true
            return
        }
        shown = false
        DispatchQueue.main.async {
            withAnimation(LieflatMotion.quarticOut(duration: 0.7)) {
                shown = true
            }
        }
    }
}

/// 细进度轨道（自左向右填充）。
private struct LFProgressTrack: View {
    let fraction: Double
    let tint: Color
    let palette: LieflatPalette
    var height: CGFloat = 3

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(palette.hairline)
                Capsule()
                    .fill(tint)
                    .frame(width: geo.size.width * CGFloat(min(max(fraction, 0), 1)) * (shown ? 1 : 0))
            }
        }
        .frame(height: height)
        .onAppear {
            guard !reduceMotion else {
                shown = true
                return
            }
            shown = false
            DispatchQueue.main.async {
                withAnimation(LieflatMotion.quarticOut(duration: 0.6)) { shown = true }
            }
        }
    }
}

/// 分类切换胶囊。
private struct LFCategoryChips: View {
    let slices: [StatsCategorySlice]
    @Binding var selectedId: String?
    let palette: LieflatPalette

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(slices) { slice in
                    let isSel = slice.id == selectedId
                    Button {
                        withAnimation(LieflatMotion.quarticOut(duration: 0.28)) {
                            selectedId = slice.id
                        }
                    } label: {
                        HStack(spacing: 6) {
                            LieflatIcon(name: .category(systemName: slice.icon),
                                        size: 14,
                                        color: isSel ? palette.onInverse : palette.ink,
                                        hairColor: isSel ? palette.onInverse.opacity(0.6) : palette.glyphHair,
                                        slotColor: isSel ? palette.inverseFill : palette.bg)
                            Text(slice.name)
                                .font(LieflatFont.small(12))
                                .foregroundStyle(isSel ? palette.onInverse : palette.ink)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSel ? palette.inverseFill : Color.clear)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(isSel ? Color.clear : palette.hairlineStrong, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("选择分类 \(slice.name)")
                }
            }
            .padding(.horizontal, 18)
        }
    }
}

/// 轻量数据格式化（内部）。
private enum LFReportFormat {
    static func yuan(_ d: Decimal) -> String {
        "¥" + StatsFormat.decimalGrouped(d)
    }

    static func signedYuan(_ d: Decimal) -> String {
        let sign = d < 0 ? "-" : "+"
        return sign + "¥" + StatsFormat.decimalGrouped(abs(d))
    }

    static func double(_ d: Decimal) -> Double {
        NSDecimalNumber(decimal: d).doubleValue
    }

    static func decimals(_ d: Decimal) -> Int {
        StatsFormat.decimalGrouped(abs(d)).contains(".") ? 2 : 0
    }

    static func compact(_ d: Decimal) -> String {
        let v = double(d)
        if abs(v) >= 10000 { return String(format: "%.1f万", v / 10000) }
        if abs(v) >= 1000 { return String(format: "%.1fk", v / 1000) }
        return StatsFormat.decimalGrouped(d)
    }

    static func monthDay(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M/d"
        return f.string(from: date)
    }

    static func time(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }
}

/// 将业务分类切片映射为 Lieflat 图表切片（最多 4 段，余量并入“其他”）。
private func lfChartSlices(from slices: [StatsCategorySlice],
                          palette: LieflatPalette,
                          limit: Int = 4) -> [LieflatChartSlice] {
    let sorted = slices.sorted { $0.amount > $1.amount }
    guard !sorted.isEmpty else { return [] }
    var result: [LieflatChartSlice] = []
    if sorted.count <= limit {
        for (idx, s) in sorted.enumerated() {
            result.append(LieflatChartSlice(id: s.id,
                                            name: s.name,
                                            value: LFReportFormat.double(s.amount),
                                            color: palette.rampColor(idx)))
        }
    } else {
        for (idx, s) in sorted.prefix(limit - 1).enumerated() {
            result.append(LieflatChartSlice(id: s.id,
                                            name: s.name,
                                            value: LFReportFormat.double(s.amount),
                                            color: palette.rampColor(idx)))
        }
        let restValue = sorted.dropFirst(limit - 1).reduce(Decimal(0)) { $0 + $1.amount }
        result.append(LieflatChartSlice(id: "__other__",
                                        name: "其他",
                                        value: LFReportFormat.double(restValue),
                                        color: palette.rampColor(limit - 1)))
    }
    return result
}

private func lfCategorySlice(from stats: StatsCategorySlice,
                             palette: LieflatPalette,
                             index: Int) -> LieflatChartSlice {
    LieflatChartSlice(id: stats.id,
                      name: stats.name,
                      value: LFReportFormat.double(stats.amount),
                      color: palette.rampColor(index))
}

// MARK: - 本月总览（更多分析 · 本月总览）

struct LieflatMonthOverviewView: View {
    @StateObject private var vm: StatsViewModel
    @State private var replay = 0

    init(month: YearMonth = .current) {
        _vm = StateObject(wrappedValue: StatsViewModel(month: month))
    }

    private var p: LieflatPalette { LieflatPalette.current }

    var body: some View {
        VStack(spacing: 0) {
            LFReportHeader(eyebrow: "MONTHLY OVERVIEW · 本月总览",
                           title: "本月总览",
                           subtitle: "\(StatsFormat.ymSubtitle(vm.month)) · 轻触图表可重播")
            ScrollView {
                VStack(spacing: 12) {
                    if vm.hasAnyData {
                        summaryCard
                        heatCard
                        donutCard
                        rankCard
                        billGroupCard
                    } else {
                        LFReportEmpty(title: "这个月还没有记录",
                                      subtitle: "记下第一笔，图表会在这里逐格点亮")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 60)
            }
            .scrollIndicators(.hidden)
        }
        .background(ThemedBackgroundLayer(kind: .stats))
        .navigationBarHidden(true)
        .hideTabBar()
        .onAppear { vm.reload() }
    }

    // MARK: summary

    private var summaryCard: some View {
        let net = vm.monthlyNet
        let neg = net < 0
        return LieflatChartCard(eyebrow: "NET · 本月净增",
                                title: "\(vm.month.month) 月收支",
                                subtitle: "收入减支出 · 每日均可回看",
                                palette: p) {
            VStack(alignment: .leading, spacing: 14) {
                LieflatCountUp(value: LFReportFormat.double(abs(net)),
                               fontSize: 34,
                               weight: .bold,
                               color: p.ink,
                               prefix: neg ? "-¥" : "+¥",
                               decimals: LFReportFormat.decimals(net),
                               duration: 0.9,
                               replay: replay)
                LFMetricStrip(items: [
                    LFMetricItem(id: "income", label: "收入", value: LFReportFormat.yuan(vm.monthlyIncome)),
                    LFMetricItem(id: "expense", label: "支出", value: LFReportFormat.yuan(vm.monthlyExpense)),
                    LFMetricItem(id: "count", label: "笔数", value: "\(vm.monthlyCount)")
                ], palette: p)
            }
        }
    }

    // MARK: heat

    private var heatCells: [LieflatHeatCell] {
        let cal = Calendar.current
        let days = vm.dailyExpenseInMonth.count
        let byDay = Dictionary(uniqueKeysWithValues: vm.dailyExpenseInMonth.map {
            ($0.id, NSDecimalNumber(decimal: $0.expense).doubleValue)
        })
        let firstWeekday: Int = {
            let comps = DateComponents(year: vm.month.year, month: vm.month.month, day: 1)
            let date = cal.date(from: comps) ?? Date()
            let wd = cal.component(.weekday, from: date) // 1 = 周日
            return (wd + 5) % 7 // 周一为 0
        }()
        var cells: [LieflatHeatCell] = []
        for i in 0..<firstWeekday {
            cells.append(LieflatHeatCell(id: -100 - i, value: -1, label: ""))
        }
        for day in 1...max(days, 1) {
            cells.append(LieflatHeatCell(id: day,
                                         value: byDay[day] ?? 0,
                                         label: "\(vm.month.month) 月 \(day) 日"))
        }
        return cells
    }

    private var heatCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.ordinal)
        let weekdayLabels = ["一", "二", "三", "四", "五", "六", "日"]
        return LieflatChartCard(eyebrow: "CALENDAR HEAT · 每日支出",
                                title: "\(vm.month.month) 月热度",
                                subtitle: "一格 = 一天 · 越深支出越高",
                                palette: cardPalette,
                                replayAction: { replay += 1 }) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 0) {
                    ForEach(weekdayLabels, id: \.self) { label in
                        Text(label)
                            .font(LieflatFont.tick(9))
                            .foregroundStyle(cardPalette.inkTertiary)
                            .frame(maxWidth: .infinity)
                    }
                }
                LieflatHeatGrid(cells: heatCells, palette: cardPalette, replay: replay)
            }
        }
        .id("heat-\(vm.month.idString)-\(vm.dailyExpenseInMonth.map { "\($0.id):\($0.expense)" }.joined())")
    }

    // MARK: donut

    private var donutCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.categorical)
        let slices = lfChartSlices(from: vm.expenseCategorySlices, palette: cardPalette)
        let top = vm.expenseCategorySlices.sorted { $0.amount > $1.amount }.first
        let pct = Int(((top?.percentage ?? 0) * 100).rounded())
        return LieflatChartCard(eyebrow: "TICK DONUT · 分类构成",
                                title: "钱花在哪些分类",
                                subtitle: "一个刻度 = 1 格占比 · 明度即数值",
                                palette: cardPalette,
                                replayAction: { replay += 1 }) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    Spacer(minLength: 0)
                    LieflatTickRing(slices: slices,
                                    centerValue: "\(pct)%",
                                    centerLabel: "\(top?.name ?? "—") · 占比第一",
                                    palette: cardPalette,
                                    replay: replay)
                    Spacer(minLength: 0)
                }
                LieflatChartLegend(slices: slices, palette: cardPalette)
            }
        }
        .id("donut-\(vm.month.idString)-\(vm.expenseCategorySlices.map { "\($0.id):\($0.amount)" }.joined())")
    }

    // MARK: rank list

    private var rankCard: some View {
        let sorted = vm.expenseCategorySlices.sorted { $0.amount > $1.amount }.prefix(5)
        return LieflatChartCard(eyebrow: "TOP CATEGORIES · 分类排行",
                                title: "开销最大的几个分类",
                                subtitle: "点选分类可继续下钻",
                                palette: p) {
            VStack(spacing: 0) {
                ForEach(Array(sorted.enumerated()), id: \.element.id) { idx, slice in
                    NavigationLink(value: CategoryDetailTarget(categoryId: slice.id)) {
                        HStack(spacing: 12) {
                            Text(String(format: "%02d", idx + 1))
                                .font(LieflatFont.tick(10))
                                .foregroundStyle(p.inkTertiary)
                                .frame(width: 22, alignment: .leading)
                            LieflatIcon(name: .category(systemName: slice.icon),
                                        size: 16, color: p.glyph, hairColor: p.glyphHair)
                            Text(slice.name)
                                .font(LieflatFont.body(14))
                                .foregroundStyle(p.ink)
                            Spacer(minLength: 8)
                            Text(LFReportFormat.yuan(slice.amount))
                                .font(LieflatFont.amount(14))
                                .foregroundStyle(p.ink)
                            LieflatIcon(name: .chevron, size: 10, color: p.inkTertiary)
                        }
                        .padding(.vertical, 11)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if idx < min(sorted.count, 5) - 1 {
                        Rectangle().fill(p.hairline).frame(height: 1)
                    }
                }
            }
        }
    }

    // MARK: bill groups

    private var billGroupCard: some View {
        let groups = Array(vm.billGroupSlices.prefix(4))
        return LieflatChartCard(eyebrow: "BILL GROUPS · 分账分析",
                                title: "钱落在哪些分组",
                                subtitle: "共 \(vm.billGroupSlices.count) 个分组 · 点选查看明细",
                                palette: p) {
            if groups.isEmpty {
                Text("本月还没有账单分组数据")
                    .font(LieflatFont.small(12))
                    .foregroundStyle(p.inkTertiary)
                    .padding(.vertical, 6)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(groups.enumerated()), id: \.element.id) { idx, group in
                        NavigationLink(value: BillGroupDetailTarget(billGroupId: group.id, month: vm.month)) {
                            HStack(spacing: 12) {
                                Text(String(format: "%02d", idx + 1))
                                    .font(LieflatFont.tick(10))
                                    .foregroundStyle(p.inkTertiary)
                                    .frame(width: 22, alignment: .leading)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(group.name)
                                        .font(LieflatFont.body(14))
                                        .foregroundStyle(p.ink)
                                    Text("\(group.count) 笔 · \(Int((group.percentage * 100).rounded()))%")
                                        .font(LieflatFont.tick(9))
                                        .foregroundStyle(p.inkTertiary)
                                }
                                Spacer(minLength: 8)
                                Text(LFReportFormat.yuan(group.amount))
                                    .font(LieflatFont.amount(14))
                                    .foregroundStyle(p.ink)
                                LieflatIcon(name: .chevron, size: 10, color: p.inkTertiary)
                            }
                            .padding(.vertical, 11)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if idx < groups.count - 1 {
                            Rectangle().fill(p.hairline).frame(height: 1)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 收支趋势（更多分析 · 收支趋势）

struct LieflatTrendReportView: View {
    @StateObject private var vm: StatsViewModel
    @State private var range: Int = 30
    @State private var replay = 0

    init(month: YearMonth = .current) {
        _vm = StateObject(wrappedValue: StatsViewModel(month: month))
    }

    private var p: LieflatPalette { LieflatPalette.current }

    private var points: [StatsDailyPoint] {
        switch range {
        case 90: return vm.dailyTrend90
        case 180: return vm.dailyTrend180
        default: return vm.dailyTrend30
        }
    }

    private var expenses: [Double] { points.map { LFReportFormat.double($0.expense) } }
    private var incomes: [Double] { points.map { LFReportFormat.double($0.income) } }

    private var totalExpense: Decimal { points.reduce(Decimal(0)) { $0 + $1.expense } }
    private var totalIncome: Decimal { points.reduce(Decimal(0)) { $0 + $1.income } }
    private var peak: StatsDailyPoint? {
        points.max { $0.expense < $1.expense }
    }

    private var axisLabels: [String] {
        guard points.count >= 3 else { return points.map { LFReportFormat.monthDay($0.date) } }
        let mid = points[points.count / 2]
        return [LFReportFormat.monthDay(points[0].date),
                LFReportFormat.monthDay(mid.date),
                LFReportFormat.monthDay(points[points.count - 1].date)]
    }

    var body: some View {
        VStack(spacing: 0) {
            LFReportHeader(eyebrow: "TREND · 收支趋势",
                           title: "每天的收入与支出",
                           subtitle: "\(StatsFormat.ymSubtitle(vm.month)) · 发丝线描出轨迹")
            ScrollView {
                VStack(spacing: 12) {
                    if points.isEmpty {
                        LFReportEmpty(title: "暂无趋势数据",
                                      subtitle: "记录流水后，这里会画出每天的收支")
                    } else {
                        rangePicker
                        chartCard
                        insightCard
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 60)
            }
            .scrollIndicators(.hidden)
        }
        .background(ThemedBackgroundLayer(kind: .stats))
        .navigationBarHidden(true)
        .hideTabBar()
        .onAppear { vm.reload() }
    }

    private var rangePicker: some View {
        HStack(spacing: 8) {
            ForEach([(30, "近 30 天"), (90, "近 90 天"), (180, "近 180 天")], id: \.0) { item in
                let isSel = item.0 == range
                Button {
                    withAnimation(LieflatMotion.quarticOut(duration: 0.28)) {
                        range = item.0
                    }
                } label: {
                    Text(item.1)
                        .font(LieflatFont.small(12))
                        .foregroundStyle(isSel ? p.onInverse : p.inkSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(isSel ? p.inverseFill : Color.clear))
                        .overlay(Capsule().strokeBorder(isSel ? Color.clear : p.hairlineStrong, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(.horizontal, 18)
    }

    private var chartCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.ordinal)
        let avg = points.isEmpty ? 0 : totalExpense / Decimal(points.count)
        return LieflatChartCard(eyebrow: "HAIRLINE TREND · 每日收支",
                                title: range == 180 ? "近半年 · 每天" : (range == 90 ? "近三个月 · 每天" : "近一个月 · 每天"),
                                subtitle: "实线 = 支出 · 虚线 = 收入 · 点按重播",
                                palette: cardPalette,
                                replayAction: { replay += 1 }) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 14) {
                    legendDot(color: cardPalette.chartAccent, text: "支出")
                    legendDot(color: cardPalette.data2, text: "收入")
                    Spacer()
                    Text("日均支出 ¥\(StatsFormat.decimalGrouped(avg))")
                        .font(LieflatFont.tick(9))
                        .foregroundStyle(cardPalette.inkTertiary)
                }
                LFLinePlot(income: incomes, expense: expenses,
                           palette: cardPalette, height: 176, replay: replay)
                    .id("trend-\(range)-\(points.count)-\(totalExpense)-\(totalIncome)")
                HStack {
                    ForEach(axisLabels, id: \.self) { label in
                        Text(label)
                            .font(LieflatFont.tick(9))
                            .foregroundStyle(cardPalette.inkTertiary)
                        if label != axisLabels.last { Spacer() }
                    }
                }
            }
        }
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text)
                .font(LieflatFont.small(11))
                .foregroundStyle(p.inkSecondary)
        }
    }

    private var insightCard: some View {
        LieflatChartCard(eyebrow: "READOUT · 读数",
                         title: "把波动压成几行数",
                         subtitle: nil,
                         palette: p) {
            VStack(alignment: .leading, spacing: 12) {
                LFMetricStrip(items: [
                    LFMetricItem(id: "expense", label: "支出合计", value: LFReportFormat.yuan(totalExpense)),
                    LFMetricItem(id: "income", label: "收入合计", value: LFReportFormat.yuan(totalIncome)),
                    LFMetricItem(id: "net", label: "净增", value: LFReportFormat.signedYuan(totalIncome - totalExpense))
                ], palette: p)
                if let peak = peak, peak.expense > 0 {
                    Rectangle().fill(p.hairline).frame(height: 1)
                    HStack(alignment: .firstTextBaseline) {
                        Text("支出峰值")
                            .font(LieflatFont.micro(10))
                            .tracking(0.6)
                            .foregroundStyle(p.inkTertiary)
                        Text(LFReportFormat.monthDay(peak.date))
                            .font(LieflatFont.body(14))
                            .foregroundStyle(p.ink)
                        Spacer()
                        Text(LFReportFormat.yuan(peak.expense))
                            .font(LieflatFont.amount(15))
                            .foregroundStyle(p.ink)
                    }
                }
            }
        }
    }
}

// MARK: - 时段分布（更多分析 · 时段分布）

struct LieflatHourlyReportView: View {
    @StateObject private var vm: StatsViewModel
    @State private var replay = 0

    init(month: YearMonth = .current) {
        _vm = StateObject(wrappedValue: StatsViewModel(month: month))
    }

    private var p: LieflatPalette { LieflatPalette.current }

    private var peak: StatsHourSlice? {
        vm.hourlyDistribution.max { $0.amount < $1.amount }
    }

    private var totalAmount: Decimal {
        vm.hourlyDistribution.reduce(Decimal(0)) { $0 + $1.amount }
    }

    var body: some View {
        VStack(spacing: 0) {
            LFReportHeader(eyebrow: "HOURLY PULSE · 时段分布",
                           title: "钱花在哪些时段",
                           subtitle: "\(StatsFormat.ymSubtitle(vm.month)) · 一天 24 格，一格一小时")
            ScrollView {
                VStack(spacing: 12) {
                    if totalAmount <= 0 {
                        LFReportEmpty(title: "本月暂无支出",
                                      subtitle: "记录支出后，这里会按小时画出 24 根刻度")
                    } else {
                        columnsCard
                        peakCard
                        blocksCard
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 60)
            }
            .scrollIndicators(.hidden)
        }
        .background(ThemedBackgroundLayer(kind: .stats))
        .navigationBarHidden(true)
        .hideTabBar()
        .onAppear { vm.reload() }
    }

    private var columnsCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.ordinal)
        let peakHour = peak?.hour ?? 0
        let data: [LFColumnDatum] = vm.hourlyDistribution.map { slice in
            let v = LFReportFormat.double(slice.amount)
            let isPeak = slice.hour == peakHour && v > 0
            return LFColumnDatum(id: "h\(slice.hour)",
                                 label: "\(slice.hour)",
                                 value: v,
                                 tint: isPeak ? cardPalette.rampColor(0) : cardPalette.rampColor(2),
                                 peakLabel: isPeak ? "¥\(StatsFormat.decimalGrouped(slice.amount))" : nil)
        }
        return LieflatChartCard(eyebrow: "24H DISTRIBUTION · 每小时支出",
                                title: "24 小时刻度",
                                subtitle: "柱高 = 该时段支出 · 最深一列是峰值",
                                palette: cardPalette,
                                replayAction: { replay += 1 }) {
            LFColumnsPlot(data: data,
                          palette: cardPalette,
                          chartHeight: 152,
                          labelStride: 6,
                          replay: replay)
                .id("hourly-\(vm.month.idString)-\(data.map { "\($0.value)" }.joined(separator: ","))")
        }
    }

    private var peakCard: some View {
        LieflatChartCard(eyebrow: "READOUT · 高峰",
                         title: "花得最凶的一小时",
                         subtitle: nil,
                         palette: p) {
            if let peak = peak, peak.amount > 0 {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(String(format: "%02d:00 - %02d:00", peak.hour, peak.hour + 1))
                            .font(LieflatFont.number(20))
                            .foregroundStyle(p.ink)
                        Text("\(peak.count) 笔支出")
                            .font(LieflatFont.small(12))
                            .foregroundStyle(p.inkTertiary)
                    }
                    Spacer()
                    Text(LFReportFormat.yuan(peak.amount))
                        .font(LieflatFont.amount(20))
                        .foregroundStyle(p.ink)
                }
            } else {
                Text("暂无数据")
                    .font(LieflatFont.small(12))
                    .foregroundStyle(p.inkTertiary)
            }
        }
    }

    private var blocks: [(label: String, range: String, hours: [Int])] {
        [
            ("凌晨", "00 - 05", Array(0...5)),
            ("早间", "06 - 11", Array(6...11)),
            ("午间", "12 - 17", Array(12...17)),
            ("晚间", "18 - 23", Array(18...23))
        ]
    }

    private var blocksCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.ordinal)
        let total = LFReportFormat.double(max(totalAmount, 1))
        return LieflatChartCard(eyebrow: "TIME BLOCKS · 时段占比",
                                title: "一天分成四段",
                                subtitle: "每一段占本月支出的比例",
                                palette: cardPalette) {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(blocks.enumerated()), id: \.offset) { idx, block in
                    let amount = block.hours.reduce(Decimal(0)) { sum, h in
                        sum + (vm.hourlyDistribution.first(where: { $0.hour == h })?.amount ?? 0)
                    }
                    let fraction = LFReportFormat.double(amount) / total
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(block.label)
                                .font(LieflatFont.body(14))
                                .foregroundStyle(cardPalette.ink)
                            Text(block.range)
                                .font(LieflatFont.tick(9))
                                .foregroundStyle(cardPalette.inkTertiary)
                            Spacer()
                            Text("\(Int((fraction * 100).rounded()))%")
                                .font(LieflatFont.number(12))
                                .foregroundStyle(cardPalette.inkSecondary)
                            Text(LFReportFormat.yuan(amount))
                                .font(LieflatFont.amount(13))
                                .foregroundStyle(cardPalette.ink)
                        }
                        LFProgressTrack(fraction: fraction,
                                        tint: cardPalette.rampColor(idx >= 3 ? 0 : 1),
                                        palette: cardPalette)
                    }
                }
            }
        }
    }
}

// MARK: - 年度对比（更多分析 · 年度对比）

struct LieflatYearReportView: View {
    @StateObject private var vm: StatsViewModel
    @State private var replay = 0

    init(month: YearMonth = .current) {
        _vm = StateObject(wrappedValue: StatsViewModel(month: month))
    }

    private var p: LieflatPalette { LieflatPalette.current }

    private var buckets: [StatsMonthBucket] { vm.last12Months }

    private var totalIncome: Decimal { buckets.reduce(Decimal(0)) { $0 + $1.income } }
    private var totalExpense: Decimal { buckets.reduce(Decimal(0)) { $0 + $1.expense } }
    private var avgExpense: Decimal {
        buckets.isEmpty ? 0 : totalExpense / Decimal(buckets.count)
    }

    private var topIncomeMonth: StatsMonthBucket? {
        buckets.max { $0.income < $1.income }
    }
    private var topExpenseMonth: StatsMonthBucket? {
        buckets.max { $0.expense < $1.expense }
    }
    private var bestNetMonth: StatsMonthBucket? {
        buckets.max { $0.net < $1.net }
    }

    var body: some View {
        VStack(spacing: 0) {
            LFReportHeader(eyebrow: "YEAR IN REVIEW · 年度对比",
                           title: "12 个月，放在一起看",
                           subtitle: "\(buckets.first?.yearMonth.year ?? vm.month.year) - \(buckets.last?.yearMonth.year ?? vm.month.year) · 共 \(buckets.count) 个月")
            ScrollView {
                VStack(spacing: 12) {
                    if buckets.isEmpty || (totalIncome <= 0 && totalExpense <= 0) {
                        LFReportEmpty(title: "还没有可对比的历史",
                                      subtitle: "记录流水后，这里会按月份放上 12 根刻度")
                    } else {
                        summaryCard
                        chartCard
                        highlightsCard
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 60)
            }
            .scrollIndicators(.hidden)
        }
        .background(ThemedBackgroundLayer(kind: .stats))
        .navigationBarHidden(true)
        .hideTabBar()
        .onAppear { vm.reload() }
    }

    private var summaryCard: some View {
        let net = totalIncome - totalExpense
        return LieflatChartCard(eyebrow: "ANNUAL SUMMARY · 年度概览",
                                title: "一年下来",
                                subtitle: "近 12 个月的累计数",
                                palette: p) {
            VStack(alignment: .leading, spacing: 14) {
                LieflatCountUp(value: LFReportFormat.double(abs(net)),
                               fontSize: 30,
                               weight: .bold,
                               color: p.ink,
                               prefix: net < 0 ? "-¥" : "+¥",
                               decimals: LFReportFormat.decimals(net),
                               duration: 0.9,
                               replay: replay)
                LFMetricStrip(items: [
                    LFMetricItem(id: "income", label: "年度收入", value: LFReportFormat.yuan(totalIncome)),
                    LFMetricItem(id: "expense", label: "年度支出", value: LFReportFormat.yuan(totalExpense)),
                    LFMetricItem(id: "avg", label: "月均支出", value: LFReportFormat.yuan(avgExpense))
                ], palette: p)
            }
        }
    }

    private var chartCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.ordinal)
        let data: [LFPairedDatum] = buckets.map { bucket in
            LFPairedDatum(id: bucket.id,
                          label: "\(bucket.yearMonth.month)",
                          income: LFReportFormat.double(bucket.income),
                          expense: LFReportFormat.double(bucket.expense))
        }
        return LieflatChartCard(eyebrow: "PAIRED COLUMNS · 月度对比",
                                title: "每月收入与支出",
                                subtitle: "每组左 = 收入 · 右 = 支出 · 单位 ¥",
                                palette: cardPalette,
                                replayAction: { replay += 1 }) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 14) {
                    legendDot(color: cardPalette.rampColor(2), text: "收入")
                    legendDot(color: cardPalette.chartAccent, text: "支出")
                    Spacer()
                }
                LFPairedColumnsPlot(data: data,
                                    incomeTint: cardPalette.rampColor(2),
                                    expenseTint: cardPalette.chartAccent,
                                    palette: cardPalette,
                                    chartHeight: 156,
                                    replay: replay)
                    .id("year-\(data.map { "\($0.income)/\($0.expense)" }.joined(separator: ","))")
                HStack {
                    Text("1")
                    Spacer()
                    Text("\(buckets.count) 月")
                }
                .font(LieflatFont.tick(9))
                .foregroundStyle(cardPalette.inkTertiary)
            }
        }
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text)
                .font(LieflatFont.small(11))
                .foregroundStyle(p.inkSecondary)
        }
    }

    private var highlightsCard: some View {
        LieflatChartCard(eyebrow: "HIGHLIGHTS · 读数",
                         title: "三个最高的月份",
                         subtitle: "按收入 / 支出 / 净增分别找峰值",
                         palette: p) {
            VStack(spacing: 0) {
                if let m = topIncomeMonth {
                    highlightRow(label: "收入最高", month: "\(m.yearMonth.year) 年 \(m.monthShort)", value: LFReportFormat.yuan(m.income), first: true)
                }
                if let m = topExpenseMonth {
                    highlightRow(label: "支出最高", month: "\(m.yearMonth.year) 年 \(m.monthShort)", value: LFReportFormat.yuan(m.expense), first: false)
                }
                if let m = bestNetMonth {
                    highlightRow(label: "净增最高", month: "\(m.yearMonth.year) 年 \(m.monthShort)", value: LFReportFormat.signedYuan(m.net), first: false)
                }
            }
        }
    }

    private func highlightRow(label: String, month: String, value: String, first: Bool) -> some View {
        VStack(spacing: 0) {
            if !first {
                Rectangle().fill(p.hairline).frame(height: 1)
            }
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(LieflatFont.micro(10))
                    .tracking(0.6)
                    .foregroundStyle(p.inkTertiary)
                    .frame(width: 60, alignment: .leading)
                Text(month)
                    .font(LieflatFont.body(14))
                    .foregroundStyle(p.ink)
                Spacer()
                Text(value)
                    .font(LieflatFont.amount(14))
                    .foregroundStyle(p.ink)
            }
            .padding(.vertical, 11)
        }
    }
}

// MARK: - 预算管理（更多分析 · 预算管理）

struct LieflatBudgetReportView: View {
    @StateObject private var vm: StatsViewModel
    @State private var replay = 0
    @State private var showSettings = false

    @AppStorage("stats.budget.custom.totalAmount") private var customTotalAmountStr: String = ""
    @AppStorage("stats.budget.custom.month") private var customTotalMonth: String = ""

    init(month: YearMonth = .current) {
        _vm = StateObject(wrappedValue: StatsViewModel(month: month))
    }

    private var p: LieflatPalette { LieflatPalette.current }

    private var todayDay: Int {
        Calendar.current.component(.day, from: Date())
    }
    private var daysInMonth: Int {
        Calendar.current.range(of: .day, in: .month, for: Date())?.count ?? 30
    }
    private var daysLeft: Int { max(0, daysInMonth - todayDay) }

    private var customTotalForCurrentMonth: Decimal? {
        guard customTotalMonth == vm.month.idString,
              !customTotalAmountStr.isEmpty,
              let v = Decimal(string: customTotalAmountStr),
              v > 0 else { return nil }
        return v
    }

    private var categoryBudgets: [(slice: StatsCategorySlice, budget: Decimal)] {
        let cal = Calendar.current
        let prevYM = vm.month.adding(months: -1)
        let prevInterval = prevYM.dateInterval(in: cal)
        let prevExpenseByCat = Dictionary(
            grouping: vm.allRecords.filter {
                prevInterval.contains($0.occurredAt) &&
                (vm.categoriesById[$0.categoryId]?.kind ?? .expense) == .expense &&
                $0.deletedAt == nil
            },
            by: { $0.categoryId }
        ).mapValues { $0.map(\.amount).reduce(Decimal(0), +) }

        return vm.expenseCategorySlices.map { slice in
            let prev = prevExpenseByCat[slice.id] ?? 0
            let raw: Decimal = prev > 0
                ? prev * Decimal(string: "1.1")!
                : slice.amount * Decimal(string: "1.2")!
            let cents = (raw as NSDecimalNumber).doubleValue
            let aligned = max(100, ceil(cents / 100) * 100)
            return (slice, Decimal(aligned))
        }
    }

    private var estimatedTotal: Decimal {
        categoryBudgets.map(\.budget).reduce(0, +)
    }
    private var totalBudget: Decimal {
        customTotalForCurrentMonth ?? estimatedTotal
    }
    private var totalPct: Double {
        guard totalBudget > 0 else { return 0 }
        return LFReportFormat.double(vm.monthlyExpense) / LFReportFormat.double(totalBudget)
    }
    private var remaining: Decimal { totalBudget - vm.monthlyExpense }
    private var dailyAvail: Decimal {
        guard daysLeft > 0, remaining > 0 else { return 0 }
        return remaining / Decimal(daysLeft)
    }

    var body: some View {
        VStack(spacing: 0) {
            LFReportHeader(eyebrow: "BUDGET · 本月预算",
                           title: "这个月的预算用了多少",
                           subtitle: "\(StatsFormat.ymSubtitle(vm.month)) · 启发式预算：上月同分类 × 1.1，向上取整到 100",
                           trailing: AnyView(settingsButton))
            ScrollView {
                VStack(spacing: 12) {
                    if vm.expenseCategorySlices.isEmpty {
                        LFReportEmpty(title: "本月暂无支出",
                                      subtitle: "记录支出后会基于历史数据估算预算")
                    } else {
                        bannerCard
                        gaugeCard
                        metricsCard
                        categoryBudgetsCard
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 60)
            }
            .scrollIndicators(.hidden)
        }
        .background(ThemedBackgroundLayer(kind: .stats))
        .navigationBarHidden(true)
        .hideTabBar()
        .onAppear { vm.reload() }
        .sheet(isPresented: $showSettings) {
            LieflatBudgetSettingsSheet(monthId: vm.month.idString,
                                       estimatedTotal: estimatedTotal,
                                       customAmountStr: $customTotalAmountStr,
                                       customMonth: $customTotalMonth)
        }
    }

    private var settingsButton: some View {
        Button {
            showSettings = true
        } label: {
            LieflatIcon(name: .gear, size: 16, color: p.ink)
                .frame(width: 38, height: 38)
                .overlay(Circle().strokeBorder(p.hairline, lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("预算设置")
    }

    private var bannerCard: some View {
        HStack(spacing: 10) {
            LieflatIcon(name: customTotalForCurrentMonth != nil ? .check : .info,
                        size: 16,
                        color: p.glyph,
                        hairColor: p.glyphHair)
            Text(customTotalForCurrentMonth != nil
                 ? "已使用自定义月度总预算 · 可点右上角调整"
                 : "预算根据上月支出 × 1.1 自动估算 · 点右上角可自定义")
                .font(LieflatFont.small(12))
                .foregroundStyle(p.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(p.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(p.hairline, lineWidth: 1)
        )
    }

    private var gaugeCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.accent)
        let cappedPct = min(totalPct, 1.0)
        let pctText = "\(Int((totalPct * 100).rounded()))%"
        return LieflatChartCard(eyebrow: "GAUGE ARC · 预算进度",
                                title: "预算环",
                                subtitle: customTotalForCurrentMonth != nil
                                    ? "自定义总预算 · 刻度逐格点亮"
                                    : "启发式预算 · 刻度逐格点亮",
                                palette: cardPalette,
                                replayAction: { replay += 1 }) {
            VStack(spacing: 12) {
                Spacer(minLength: 0)
                LieflatGaugeArc(fraction: cappedPct,
                                valueText: pctText,
                                label: "预算已用",
                                detail: "\(LFReportFormat.yuan(vm.monthlyExpense)) / \(LFReportFormat.yuan(totalBudget))",
                                palette: cardPalette,
                                replay: replay)
                Spacer(minLength: 0)
                if totalPct > 1 {
                    HStack(spacing: 6) {
                        LieflatIcon(name: .warning, size: 12,
                                    color: cardPalette.chartAccent, hairColor: cardPalette.glyphHair)
                        Text("已超支 \(LFReportFormat.yuan(vm.monthlyExpense - totalBudget))")
                            .font(LieflatFont.small(12))
                            .foregroundStyle(cardPalette.ink)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .id("budget-gauge-\(totalPct)-\(totalBudget)")
    }

    private var metricsCard: some View {
        LieflatChartCard(eyebrow: "RUNWAY · 每日可用",
                         title: "接下来还能怎么花",
                         subtitle: nil,
                         palette: p) {
            LFMetricStrip(items: [
                LFMetricItem(id: "left",
                             label: remaining < 0 ? "已超支" : "剩余",
                             value: LFReportFormat.yuan(remaining < 0 ? -remaining : remaining)),
                LFMetricItem(id: "days", label: "剩余天数", value: "\(daysLeft)"),
                LFMetricItem(id: "daily",
                             label: "日均可用",
                             value: remaining > 0 ? LFReportFormat.yuan(dailyAvail) : "—")
            ], palette: p)
        }
    }

    private var categoryBudgetsCard: some View {
        LieflatChartCard(eyebrow: "BY CATEGORY · 分类预算",
                         title: "每个分类花到哪了",
                         subtitle: "发丝轨道 = 已用 / 预算",
                         palette: p) {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(categoryBudgets.enumerated()), id: \.element.slice.id) { idx, item in
                    let used = item.slice.amount
                    let budget = max(item.budget, 1)
                    let fraction = LFReportFormat.double(used) / LFReportFormat.double(budget)
                    let over = used > item.budget
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 10) {
                            LieflatIcon(name: .category(systemName: item.slice.icon),
                                        size: 16, color: p.glyph, hairColor: p.glyphHair)
                            Text(item.slice.name)
                                .font(LieflatFont.body(14))
                                .foregroundStyle(p.ink)
                            if over {
                                Text("超支")
                                    .font(LieflatFont.micro(9))
                                    .tracking(0.5)
                                    .foregroundStyle(p.ink)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .overlay(
                                        Capsule().strokeBorder(p.hairlineStrong, lineWidth: 1)
                                    )
                            }
                            Spacer(minLength: 6)
                            Text("\(LFReportFormat.yuan(used)) / \(LFReportFormat.yuan(item.budget))")
                                .font(LieflatFont.number(11, weight: .medium))
                                .foregroundStyle(p.inkSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        LFProgressTrack(fraction: fraction,
                                        tint: p.ink,
                                        palette: p)
                    }
                    .id("budget-row-\(idx)-\(used)-\(item.budget)")
                }
            }
        }
    }
}

private struct LieflatBudgetSettingsSheet: View {
    let monthId: String
    let estimatedTotal: Decimal
    @Binding var customAmountStr: String
    @Binding var customMonth: String

    @Environment(\.dismiss) private var dismiss
    @State private var input: String = ""

    private var p: LieflatPalette { LieflatPalette.current }

    private var hasCustomForMonth: Bool {
        customMonth == monthId && !customAmountStr.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("自定义月度总预算")
                    .font(LieflatFont.title(20))
                    .foregroundStyle(p.ink)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    LieflatIcon(name: .add, size: 16, color: p.inkTertiary)
                        .rotationEffect(.degrees(45))
                        .frame(width: 34, height: 34)
                        .overlay(Circle().strokeBorder(p.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("关闭")
            }
            Text("当前启发式估算 \(LFReportFormat.yuan(estimatedTotal))。输入本月总预算后保存，仅对 \(monthId) 生效。")
                .font(LieflatFont.small(12))
                .foregroundStyle(p.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            TextField("输入月度总预算", text: $input)
                .keyboardType(.decimalPad)
                .font(LieflatFont.number(18))
                .foregroundStyle(p.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(p.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(p.hairlineStrong, lineWidth: 1)
                )
            HStack(spacing: 10) {
                Button {
                    save()
                } label: {
                    Text("保存")
                        .font(LieflatFont.body(14))
                        .foregroundStyle(p.onInverse)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(p.inverseFill))
                }
                .buttonStyle(.plain)
                Button {
                    customAmountStr = ""
                    customMonth = ""
                    dismiss()
                } label: {
                    Text("使用估算")
                        .font(LieflatFont.body(14))
                        .foregroundStyle(p.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .overlay(Capsule().strokeBorder(p.hairlineStrong, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(ThemedBackgroundLayer(kind: .stats))
        .presentationDetents([.medium])
        .onAppear {
            if hasCustomForMonth { input = customAmountStr }
        }
    }

    private func save() {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let v = Decimal(string: trimmed), v > 0 else { return }
        let normalized = StatsFormat.decimalGrouped(v)
            .replacingOccurrences(of: ",", with: "")
        customAmountStr = normalized
        customMonth = monthId
        dismiss()
    }
}

// MARK: - 分类明细（更多分析 · 分类明细）

struct LieflatCategoryReportView: View {
    let preferredCategoryId: String?
    @StateObject private var vm: StatsViewModel
    @State private var selectedId: String? = nil
    @State private var replay = 0

    init(preferredCategoryId: String? = nil, month: YearMonth = .current) {
        self.preferredCategoryId = preferredCategoryId
        _vm = StateObject(wrappedValue: StatsViewModel(month: month))
    }

    private var p: LieflatPalette { LieflatPalette.current }

    private var slices: [StatsCategorySlice] {
        vm.expenseCategorySlices.sorted { $0.amount > $1.amount }
    }

    private var selectedSlice: StatsCategorySlice? {
        if let selectedId, let hit = slices.first(where: { $0.id == selectedId }) {
            return hit
        }
        if let preferredCategoryId, let hit = slices.first(where: { $0.id == preferredCategoryId }) {
            return hit
        }
        return slices.first
    }

    private var monthRecords: [Record] {
        guard let selected = selectedSlice else { return [] }
        let interval = vm.month.dateInterval(in: Calendar.current)
        return vm.allRecords.filter {
            $0.deletedAt == nil &&
            $0.categoryId == selected.id &&
            (vm.categoriesById[$0.categoryId]?.kind ?? .expense) == .expense &&
            interval.contains($0.occurredAt)
        }.sorted { $0.occurredAt > $1.occurredAt }
    }

    private var prevMonthAmount: Decimal {
        guard let selected = selectedSlice else { return 0 }
        let prevYM = vm.month.adding(months: -1)
        let interval = prevYM.dateInterval(in: Calendar.current)
        return vm.allRecords.filter {
            $0.deletedAt == nil &&
            $0.categoryId == selected.id &&
            interval.contains($0.occurredAt)
        }.reduce(Decimal(0)) { $0 + $1.amount }
    }

    private var monthDelta: Double? {
        guard let selected = selectedSlice, prevMonthAmount > 0 else { return nil }
        let cur = LFReportFormat.double(selected.amount)
        let prev = LFReportFormat.double(prevMonthAmount)
        return (cur - prev) / prev
    }

    private var avgPerRecord: Decimal {
        guard !monthRecords.isEmpty else { return 0 }
        return (selectedSlice?.amount ?? 0) / Decimal(monthRecords.count)
    }

    private var sixMonths: [(label: String, amount: Decimal, isCurrent: Bool)] {
        guard let selected = selectedSlice else { return [] }
        let cal = Calendar.current
        return (0..<6).reversed().map { offset in
            let ym = vm.month.adding(months: -offset)
            let interval = ym.dateInterval(in: cal)
            let amount = vm.allRecords.filter {
                $0.deletedAt == nil &&
                $0.categoryId == selected.id &&
                interval.contains($0.occurredAt)
            }.reduce(Decimal(0)) { $0 + $1.amount }
            return ("\(ym.month)月", amount, offset == 0)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            LFReportHeader(eyebrow: "CATEGORY DRILL · 分类明细",
                           title: selectedSlice?.name ?? "分类明细",
                           subtitle: "\(StatsFormat.ymSubtitle(vm.month)) · 单分类下钻")
            ScrollView {
                VStack(spacing: 12) {
                    if slices.isEmpty {
                        LFReportEmpty(title: "本月暂无支出",
                                      subtitle: "记录支出后可在这里按分类下钻")
                    } else {
                        LFCategoryChips(slices: slices,
                                        selectedId: Binding(
                                            get: { selectedSlice?.id },
                                            set: { newId in selectedId = newId }
                                        ),
                                        palette: p)
                        heroCard
                        trendCard
                        recordsCard
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 60)
            }
            .scrollIndicators(.hidden)
        }
        .background(ThemedBackgroundLayer(kind: .stats))
        .navigationBarHidden(true)
        .hideTabBar()
        .onAppear {
            vm.reload()
            if selectedId == nil {
                selectedId = preferredCategoryId ?? slices.first?.id
            }
        }
    }

    private var heroCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.categorical)
        guard let selected = selectedSlice else {
            return AnyView(EmptyView())
        }
        return AnyView(
            LieflatChartCard(eyebrow: "THIS MONTH · 本月支出",
                             title: selected.name,
                             subtitle: "\(monthRecords.count) 笔 · 笔均 \(LFReportFormat.yuan(avgPerRecord))",
                             palette: cardPalette) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        LieflatIcon(name: .category(systemName: selected.icon),
                                    size: 34,
                                    color: cardPalette.chartAccent,
                                    hairColor: cardPalette.glyphHair,
                                    slotColor: cardPalette.bg)
                        LieflatCountUp(value: LFReportFormat.double(selected.amount),
                                       fontSize: 32,
                                       weight: .bold,
                                       color: cardPalette.ink,
                                       prefix: "¥",
                                       decimals: LFReportFormat.decimals(selected.amount),
                                       duration: 0.9,
                                       replay: replay)
                    }
                    LFMetricStrip(items: [
                        LFMetricItem(id: "count", label: "笔数", value: "\(monthRecords.count)"),
                        LFMetricItem(id: "avg", label: "笔均", value: LFReportFormat.yuan(avgPerRecord)),
                        LFMetricItem(id: "mom",
                                     label: "环比",
                                     value: monthDelta.map { String(format: "%+.1f%%", $0 * 100) } ?? "—",
                                     note: prevMonthAmount > 0 ? "上月 \(LFReportFormat.yuan(prevMonthAmount))" : "上月无记录")
                    ], palette: cardPalette)
                }
            }
            .padding(.horizontal, 18)
            .id("cat-hero-\(selected.id)-\(selected.amount)")
        )
    }

    private var trendCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.ordinal)
        let data = sixMonths.enumerated().map { idx, item -> LFColumnDatum in
            let lastIdx = sixMonths.count - 1
            let tint = item.isCurrent
                ? cardPalette.chartAccent
                : cardPalette.rampColor(2)
            return LFColumnDatum(id: "m\(idx)",
                                 label: item.label,
                                 value: LFReportFormat.double(item.amount),
                                 tint: tint)
        }
        return LieflatChartCard(eyebrow: "6-MONTH TRACE · 近 6 个月",
                                title: "\(selectedSlice?.name ?? "分类") · 近 6 个月",
                                subtitle: "每根刻度 = 一个月的支出",
                                palette: cardPalette,
                                replayAction: { replay += 1 }) {
            LFColumnsPlot(data: data,
                          palette: cardPalette,
                          chartHeight: 132,
                          labelStride: 1,
                          replay: replay)
                .id("cat-trend-\(selectedSlice?.id ?? "")-\(data.map { "\($0.value)" }.joined(separator: ","))")
        }
        .padding(.horizontal, 18)
    }

    private var recordsCard: some View {
        let rows = Array(monthRecords.prefix(20))
        return LieflatChartCard(eyebrow: "RECORDS · 本月明细",
                                title: "最近流水",
                                subtitle: rows.isEmpty ? "本月暂无流水" : "共 \(monthRecords.count) 笔 · 展示最近 \(rows.count) 笔",
                                palette: p) {
            if rows.isEmpty {
                Text("这个分类本月还没有记录")
                    .font(LieflatFont.small(12))
                    .foregroundStyle(p.inkTertiary)
                    .padding(.vertical, 6)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { idx, record in
                        LFRecordRow(record: record,
                                    category: vm.categoriesById[record.categoryId],
                                    palette: p,
                                    showsTime: false)
                        if idx < rows.count - 1 {
                            Rectangle().fill(p.hairline).frame(height: 1)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 18)
    }
}

// MARK: - 分账分析（更多分析 · 分账分析）

struct LieflatBillGroupView: View {
    @StateObject private var vm: StatsViewModel
    @State private var replay = 0

    init(month: YearMonth = .current) {
        _vm = StateObject(wrappedValue: StatsViewModel(month: month))
    }

    private var p: LieflatPalette { LieflatPalette.current }

    var body: some View {
        VStack(spacing: 0) {
            LFReportHeader(eyebrow: "BILL GROUPS · 分账分析",
                           title: "账单分组",
                           subtitle: "\(StatsFormat.ymSubtitle(vm.month)) · 支出按分组排队")
            ScrollView {
                VStack(spacing: 12) {
                    if vm.billGroupSlices.isEmpty {
                        LFReportEmpty(title: "暂无账单分组数据",
                                      subtitle: "添加流水后自动按分组统计")
                    } else {
                        rankCard
                        listCard
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 60)
            }
            .scrollIndicators(.hidden)
        }
        .background(ThemedBackgroundLayer(kind: .stats))
        .navigationBarHidden(true)
        .hideTabBar()
        .onAppear { vm.reload() }
    }

    private var rankCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.categorical)
        let items = vm.billGroupSlices.prefix(8).map { slice in
            LieflatRankItem(id: slice.id,
                            name: slice.name,
                            value: LFReportFormat.double(slice.amount))
        }
        return LieflatChartCard(eyebrow: "RANK TICKS · 分组排行",
                                title: "支出落在哪些分组",
                                subtitle: "一行一组 · 刻度从左往右读",
                                palette: cardPalette,
                                replayAction: { replay += 1 }) {
            LieflatRankTicks(items: Array(items),
                             palette: cardPalette,
                             replay: replay)
                .id("groups-rank-\(items.map { "\($0.id):\($0.value)" }.joined(separator: ","))")
        }
    }

    private var listCard: some View {
        let groups = vm.billGroupSlices
        return LieflatChartCard(eyebrow: "ALL GROUPS · 全部分组",
                                title: "共 \(groups.count) 个分组",
                                subtitle: "总支出 \(LFReportFormat.yuan(vm.monthlyExpense)) · 点选查看详情",
                                palette: p) {
            VStack(spacing: 0) {
                ForEach(Array(groups.enumerated()), id: \.element.id) { idx, group in
                    NavigationLink(value: BillGroupDetailTarget(billGroupId: group.id, month: vm.month)) {
                        HStack(spacing: 12) {
                            Text(String(format: "%02d", idx + 1))
                                .font(LieflatFont.tick(10))
                                .foregroundStyle(p.inkTertiary)
                                .frame(width: 22, alignment: .leading)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(group.name)
                                    .font(LieflatFont.body(14))
                                    .foregroundStyle(p.ink)
                                Text("\(group.count) 笔 · \(Int((group.percentage * 100).rounded()))%")
                                    .font(LieflatFont.tick(9))
                                    .foregroundStyle(p.inkTertiary)
                            }
                            Spacer(minLength: 8)
                            Text(LFReportFormat.yuan(group.amount))
                                .font(LieflatFont.amount(14))
                                .foregroundStyle(p.ink)
                            LieflatIcon(name: .chevron, size: 10, color: p.inkTertiary)
                        }
                        .padding(.vertical, 11)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if idx < groups.count - 1 {
                        Rectangle().fill(p.hairline).frame(height: 1)
                    }
                }
            }
        }
    }
}

// MARK: - 分账详情（分账分析下钻）

struct LieflatBillGroupDetailView: View {
    let billGroupId: String
    @StateObject private var vm: StatsViewModel
    @State private var replay = 0

    init(billGroupId: String, month: YearMonth) {
        self.billGroupId = billGroupId
        _vm = StateObject(wrappedValue: StatsViewModel(month: month))
    }

    private var p: LieflatPalette { LieflatPalette.current }

    private var groupName: String {
        (try? SQLiteBillGroupRepository.shared.find(id: billGroupId))?.name ?? "账单分组"
    }

    private var filteredRecords: [Record] {
        let monthInterval = vm.month.dateInterval(in: Calendar.current)
        return vm.allRecords.filter { r in
            r.billGroupId == billGroupId
            && r.deletedAt == nil
            && (vm.categoriesById[r.categoryId]?.kind ?? .expense) == .expense
            && monthInterval.contains(r.occurredAt)
        }.sorted { $0.occurredAt > $1.occurredAt }
    }

    private var categorySlices: [StatsCategorySlice] {
        let records = filteredRecords
        guard !records.isEmpty else { return [] }
        var byCat: [String: (amount: Decimal, count: Int)] = [:]
        for r in records {
            var s = byCat[r.categoryId] ?? (0, 0)
            s.amount += r.amount
            s.count += 1
            byCat[r.categoryId] = s
        }
        let total = records.map(\.amount).reduce(Decimal(0), +)
        let totalDouble = LFReportFormat.double(total)
        return byCat.compactMap { (cid, s) -> StatsCategorySlice? in
            guard let cat = vm.categoriesById[cid] else { return nil }
            let pct = totalDouble > 0 ? LFReportFormat.double(s.amount) / totalDouble : 0
            return StatsCategorySlice(
                id: cid, name: cat.name, icon: cat.icon,
                kind: cat.kind, tone: NotionColorMapper.from(colorHex: cat.colorHex),
                amount: s.amount, count: s.count, percentage: pct
            )
        }.sorted { $0.amount > $1.amount }
    }

    private var totalAmount: Decimal {
        filteredRecords.reduce(Decimal(0)) { $0 + $1.amount }
    }

    var body: some View {
        VStack(spacing: 0) {
            LFReportHeader(eyebrow: "BILL GROUP · 分组详情",
                           title: groupName,
                           subtitle: "\(StatsFormat.ymSubtitle(vm.month)) · \(filteredRecords.count) 笔 · 合计 \(LFReportFormat.yuan(totalAmount))")
            ScrollView {
                VStack(spacing: 12) {
                    if filteredRecords.isEmpty {
                        LFReportEmpty(title: "该分组暂无流水",
                                      subtitle: "本月没有归属于此分组的记录")
                    } else {
                        donutCard
                        recordsCard
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 60)
            }
            .scrollIndicators(.hidden)
        }
        .background(ThemedBackgroundLayer(kind: .stats))
        .navigationBarHidden(true)
        .hideTabBar()
        .onAppear { vm.reload() }
    }

    private var donutCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.categorical)
        let slices = lfChartSlices(from: categorySlices, palette: cardPalette)
        let top = categorySlices.first
        let pct = Int(((top?.percentage ?? 0) * 100).rounded())
        return LieflatChartCard(eyebrow: "TICK DONUT · 分类构成",
                                title: "钱花在哪些分类",
                                subtitle: "一个刻度 = 1 格占比 · 明度即数值",
                                palette: cardPalette,
                                replayAction: { replay += 1 }) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    Spacer(minLength: 0)
                    LieflatTickRing(slices: slices,
                                    centerValue: "\(pct)%",
                                    centerLabel: "\(top?.name ?? "—") · 占比第一",
                                    palette: cardPalette,
                                    replay: replay)
                    Spacer(minLength: 0)
                }
                VStack(spacing: 0) {
                    ForEach(Array(slices.enumerated()), id: \.element.id) { idx, slice in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(slice.color)
                                .frame(width: 6, height: 6)
                            Text(slice.name)
                                .font(LieflatFont.small(12))
                                .foregroundStyle(cardPalette.ink)
                            Spacer(minLength: 6)
                            if slice.name == "其他" {
                                Text("余下 \(max(categorySlices.count - 3, 0)) 类")
                                    .font(LieflatFont.tick(9))
                                    .foregroundStyle(cardPalette.inkTertiary)
                            }
                            Text(LFReportFormat.yuan(Decimal(slice.value)))
                                .font(LieflatFont.number(12))
                                .foregroundStyle(cardPalette.inkSecondary)
                        }
                        .padding(.vertical, 6)
                        if idx < slices.count - 1 {
                            Rectangle().fill(cardPalette.hairline).frame(height: 1)
                        }
                    }
                }
            }
        }
        .id("group-donut-\(billGroupId)-\(categorySlices.map { "\($0.id):\($0.amount)" }.joined())")
    }

    private var recordsCard: some View {
        let rows = filteredRecords
        return LieflatChartCard(eyebrow: "RECORDS · 流水明细",
                                title: "共 \(rows.count) 笔",
                                subtitle: nil,
                                palette: p) {
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element.id) { idx, record in
                    LFRecordRow(record: record,
                                category: vm.categoriesById[record.categoryId],
                                palette: p,
                                showsTime: true)
                    if idx < rows.count - 1 {
                        Rectangle().fill(p.hairline).frame(height: 1)
                    }
                }
            }
        }
    }
}

// MARK: - 紧凑流水行（分类明细 / 分账详情共用）

private struct LFRecordRow: View {
    let record: Record
    let category: Category?
    let palette: LieflatPalette
    let showsTime: Bool

    private var isIncome: Bool { (category?.kind ?? .expense) == .income }

    private var amountText: String {
        let sign = isIncome ? "+" : "-"
        return sign + "¥" + StatsFormat.decimalGrouped(abs(record.amount))
    }

    private var subtitle: String {
        let date = LFReportFormat.monthDay(record.occurredAt)
        if showsTime {
            return "\(date) \(LFReportFormat.time(record.occurredAt))"
        }
        return date
    }

    var body: some View {
        HStack(spacing: 12) {
            if let category {
                LieflatIcon(name: .category(systemName: category.icon),
                            size: 18,
                            color: palette.glyph,
                            hairColor: palette.glyphHair)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text((record.note?.isEmpty == false ? record.note! : (category?.name ?? "未分类")))
                    .font(LieflatFont.body(14))
                    .foregroundStyle(palette.ink)
                    .lineLimit(1)
                Text(subtitle + " · " + (isIncome ? "收入" : "支出"))
                    .font(LieflatFont.tick(9))
                    .foregroundStyle(palette.inkTertiary)
            }
            Spacer(minLength: 8)
            Text(amountText)
                .font(LieflatFont.amount(14))
                .foregroundStyle(palette.ink)
        }
        .padding(.vertical, 11)
    }
}
