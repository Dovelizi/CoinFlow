// LieflatStatsHubView.swift
//
// CoinFlow · Lieflat Mono · 统计 Tab
//
// 规则来源：~/.claude/skills/lieflat-charts
// - 统计首页 = 一页编辑读本：刊头、大数字、刻度环 / 发丝折线 / 砌砖柱 /
//   仪表弧 / 日历热力 / 排行刻度，全部为自绘组件
// - 动效：进入逐格退让、quarticOut 快进快停；点击图表可重播；
//   accessibilityReduceMotion 下直接终态
// - 四套色彩体系（灰黑 / 青瓷蓝 / 椰林绿 / 编辑部红）共用这一套版式

import SwiftUI

struct LieflatStatsHubView: View {
    @StateObject private var vm = StatsViewModel()
    @State private var navPath: NavigationPath = NavigationPath()
    @State private var showMonthPicker = false
    @State private var replayAll = 0
    @EnvironmentObject private var tabBarVisibility: TabBarVisibility

    @AppStorage("stats.budget.custom.totalAmount") private var customTotalAmountStr: String = ""
    @AppStorage("stats.budget.custom.month") private var customTotalMonth: String = ""

    private var palette: LieflatPalette { LieflatPalette.current }

    private var monthCode: String {
        String(format: "%04d.%02d", vm.month.year, vm.month.month)
    }

    var body: some View {
        NavigationStack(path: $navPath) {
            ZStack {
                ThemedBackgroundLayer(kind: .stats)
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            Color.clear.frame(height: 0).tabBarScrollAnchor()
                            masthead
                            summaryCard.id("summary")
                            if vm.expenseCategorySlices.isEmpty && vm.monthlyCount == 0 {
                                emptyCard
                            } else {
                                donutCard.id("donut")
                                trendCard.id("trend")
                                rungCard.id("rung")
                                gaugeCard.id("gauge")
                                heatCard.id("heat")
                                rankCard.id("rank")
                            }
                            moreReportsCard.id("more")
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 10)
                        .padding(.bottom, 112)
                    }
                    .scrollIndicators(.hidden)
                    .trackScrollForTabBar(tabBarVisibility)
                    .onAppear {
                        #if DEBUG
                        if let anchor = ProcessInfo.processInfo.environment["COINFLOW_STATS_ANCHOR"] {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                                proxy.scrollTo(anchor, anchor: .top)
                            }
                        }
                        if let raw = ProcessInfo.processInfo.environment["COINFLOW_ANALYSIS_DEST"],
                           let dest = StatsAnalysisDestination(rawValue: raw) {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                                navPath.append(dest)
                            }
                        }
                        if let gid = ProcessInfo.processInfo.environment["COINFLOW_BILL_GROUP_ID"] {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                                navPath.append(BillGroupDetailTarget(billGroupId: gid, month: vm.month))
                            }
                        }
                        if let cid = ProcessInfo.processInfo.environment["COINFLOW_CATEGORY_ID"] {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                                navPath.append(CategoryDetailTarget(categoryId: cid))
                            }
                        }
                        #endif
                    }
                }
            }
            .navigationBarHidden(true)
            .enableInteractivePop()
            .onAppear { vm.reload() }
            .navigationDestination(for: StatsAnalysisDestination.self) { dest in
                destinationView(dest)
            }
            .navigationDestination(for: CategoryDetailTarget.self) { target in
                if LGAThemeRuntime.isLieflat {
                    LieflatCategoryReportView(preferredCategoryId: target.categoryId, month: vm.month)
                } else {
                    StatsCategoryDetailView(preferredCategoryId: target.categoryId, month: vm.month)
                }
            }
            .navigationDestination(for: BillGroupDetailTarget.self) { target in
                if LGAThemeRuntime.isLieflat {
                    LieflatBillGroupDetailView(billGroupId: target.billGroupId, month: target.month)
                } else {
                    StatsBillGroupDetailView(billGroupId: target.billGroupId, month: target.month)
                }
            }
            .navigationDestination(for: AASplitListDestination.self) { dest in
                AASplitDetailView(ledgerId: dest.ledgerId)
            }
            .sheet(isPresented: $showMonthPicker) {
                StatsMonthPickerSheet(selected: vm.month) { picked in
                    vm.month = picked
                    replayAll += 1
                }
                .presentationDetents([.height(440)])
                .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - Masthead / summary

    private var masthead: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("MONTHLY PULSE · \(monthCode)")
                .font(LieflatFont.eyebrow(10))
                .tracking(1.4)
                .foregroundStyle(palette.inkTertiary)
            HStack(alignment: .center, spacing: 12) {
                Text("统计")
                    .font(LieflatFont.display(28))
                    .foregroundStyle(palette.ink)
                Spacer()
                Button { showMonthPicker = true } label: {
                    HStack(spacing: 5) {
                        Text("\(vm.month.year) 年 \(vm.month.month) 月")
                            .font(LieflatFont.small(12))
                        Text("⌄")
                            .font(LieflatFont.small(12))
                            .offset(y: -1)
                    }
                    .foregroundStyle(palette.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("选择月份")
            }
            Rectangle()
                .fill(palette.hairline)
                .frame(height: 1)
        }
    }

    private var summaryCard: some View {
        let net = NSDecimalNumber(decimal: vm.monthlyNet).doubleValue
        let isNeg = net < 0
        let sign = isNeg ? "−" : "+"
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("本月净增")
                    .font(LieflatFont.micro(11))
                    .foregroundStyle(palette.inkTertiary)
                Spacer()
                Button {
                    replayAll += 1
                } label: {
                    Text("重播图表 ↻")
                        .font(LieflatFont.micro(10))
                        .foregroundStyle(palette.inkSecondary)
                }
                .buttonStyle(.plain)
            }
            LieflatCountUp(value: abs(net),
                           fontSize: 42,
                           weight: .bold,
                           color: palette.ink,
                           prefix: sign + "¥",
                           duration: 0.9,
                           replay: replayAll)
                .amountAutoFit(base: 42, scaleFloor: 0.45)
            HStack(alignment: .top, spacing: 0) {
                summaryMetric("收入", "¥" + AmountFormatter.display(vm.monthlyIncome))
                summaryDivider
                summaryMetric("支出", "¥" + AmountFormatter.display(vm.monthlyExpense))
                summaryDivider
                summaryMetric("笔数", "\(vm.monthlyCount)")
            }
            .padding(.top, 2)
            Text("轻触任意图表可重播动效 · 发丝线分卡、无阴影无渐变")
                .font(LieflatFont.micro(10))
                .foregroundStyle(palette.inkTertiary)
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

    private func summaryMetric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(LieflatFont.micro(10))
                .foregroundStyle(palette.inkTertiary)
            Text(value)
                .font(LieflatFont.number(14, weight: .semibold))
                .foregroundStyle(palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var summaryDivider: some View {
        Rectangle()
            .fill(palette.hairline)
            .frame(width: 1, height: 32)
            .padding(.horizontal, 12)
    }

    private var emptyCard: some View {
        VStack(spacing: 10) {
            LieflatIcon(name: .stats, size: 30, color: palette.inkTertiary, hairColor: palette.inkFaint, slotColor: palette.bg)
            Text("这个月还没有记录")
                .font(LieflatFont.headline(15))
                .foregroundStyle(palette.ink)
            Text("记下第一笔，图表会在这里逐格点亮")
                .font(LieflatFont.small(12))
                .foregroundStyle(palette.inkSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }

    // MARK: - Charts data helpers

    private func expenseSlices(palette: LieflatPalette) -> [LieflatChartSlice] {
        let sorted = vm.expenseCategorySlices.sorted { $0.amount > $1.amount }
        guard !sorted.isEmpty else { return [] }
        var result: [LieflatChartSlice] = []
        let top = Array(sorted.prefix(3))
        for (idx, slice) in top.enumerated() {
            result.append(LieflatChartSlice(id: slice.id,
                                            name: slice.name,
                                            value: NSDecimalNumber(decimal: slice.amount).doubleValue,
                                            color: palette.rampColor(idx)))
        }
        if sorted.count > 3 {
            let others = sorted.dropFirst(3).reduce(Decimal(0)) { $0 + $1.amount }
            result.append(LieflatChartSlice(id: "other",
                                            name: "其他",
                                            value: NSDecimalNumber(decimal: others).doubleValue,
                                            color: palette.rampColor(3)))
        }
        return result
    }

    private var donutCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.categorical)
        let slices = expenseSlices(palette: cardPalette)
        let top = slices.first
        let fraction = top.map { s -> Double in
            let total = slices.reduce(0) { $0 + $1.value }
            return total > 0 ? s.value / total : 0
        } ?? 0
        let pct = Int((fraction * 100).rounded())
        return LieflatChartCard(eyebrow: "TICK DONUT · 分类占比",
                                title: "钱花在哪些分类",
                                subtitle: "一个刻度 = 1 格占比 · 明度即数值",
                                palette: cardPalette) {
            VStack(spacing: 14) {
                HStack {
                    Spacer()
                    LieflatTickRing(slices: slices,
                                    centerValue: "\(pct)%",
                                    centerLabel: "\(top?.name ?? "—") · 占比第一",
                                    palette: cardPalette,
                                    replay: replayAll)
                    Spacer()
                }
                LieflatChartLegend(slices: slices, palette: cardPalette)
            }
        }
    }

    private var dailyValues: [Double] {
        vm.dailyExpenseInMonth.map { NSDecimalNumber(decimal: $0.expense).doubleValue }
    }

    private var trendCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.ordinal)
        let values = dailyValues
        let days = values.count
        let avg: Double? = days > 0
            ? NSDecimalNumber(decimal: vm.monthlyExpense).doubleValue / Double(days)
            : nil
        let points = values.enumerated().map { LieflatTrendPoint(id: $0.offset + 1, value: $0.element) }
        let labels: [String] = {
            guard days > 2 else { return [] }
            return ["\(vm.month.month)/1", "\(vm.month.month)/\(days / 2)", "\(vm.month.month)/\(days)"]
        }()
        return LieflatChartCard(eyebrow: "HAIRLINE TREND · 日支出趋势",
                                title: "这个月每天的支出",
                                subtitle: "一条发丝线 = 一天 · 点按折线重播",
                                palette: cardPalette) {
            if points.count > 1 {
                VStack(spacing: 8) {
                    LieflatTrendLine(points: points,
                                     xLabels: labels,
                                     average: avg,
                                     averageLabel: avg.map { "日均 ¥" + LieflatNumber.integer($0) },
                                     palette: cardPalette,
                                     replay: replayAll)
                    HStack {
                        Text("最高 \(days == 0 ? "—" : "¥" + LieflatNumber.integer(values.max() ?? 0))")
                        Spacer()
                        Text("共 \(days) 天")
                    }
                    .font(LieflatFont.tick(9))
                    .foregroundStyle(cardPalette.inkTertiary)
                }
            } else {
                chartEmpty("本月还没有日支出曲线")
            }
        }
    }

    private var rungCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.categorical)
        let sorted = vm.expenseCategorySlices.sorted { $0.amount > $1.amount }
        let items = Array(sorted.prefix(4)).map { slice in
            LieflatRungItem(id: slice.id,
                            name: slice.name,
                            value: NSDecimalNumber(decimal: slice.amount).doubleValue)
        }
        return LieflatChartCard(eyebrow: "RUNG BARS · 分类支出",
                                title: "按分类砌起来",
                                subtitle: "一格代表固定金额 · 自下而上砌砖",
                                palette: cardPalette) {
            if items.isEmpty {
                chartEmpty("暂无分类支出")
            } else {
                LieflatRungBars(items: items,
                                palette: cardPalette,
                                replay: replayAll)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    // 预算：自定义总预算优先，否则沿用 StatsBudgetView 的启发式估算
    private var customTotalForCurrentMonth: Decimal? {
        guard customTotalMonth == vm.month.idString,
              !customTotalAmountStr.isEmpty,
              let v = Decimal(string: customTotalAmountStr),
              v > 0 else { return nil }
        return v
    }

    private var heuristicTotalBudget: Decimal {
        let cal = Calendar.current
        let prevYM = vm.month.adding(months: -1)
        let prevInterval = prevYM.dateInterval(in: cal)
        let prevExpenseByCat = Dictionary(
            grouping: vm.allRecords.filter {
                prevInterval.contains($0.occurredAt) &&
                (vm.categoriesById[$0.categoryId]?.kind ?? .expense) == .expense
            },
            by: { $0.categoryId }
        ).mapValues { $0.map(\.amount).reduce(Decimal(0), +) }
        return vm.expenseCategorySlices.map { slice -> Decimal in
            let prev = prevExpenseByCat[slice.id] ?? 0
            let raw: Decimal = prev > 0
                ? prev * Decimal(string: "1.1")!
                : slice.amount * Decimal(string: "1.2")!
            let cents = (raw as NSDecimalNumber).doubleValue
            let aligned = max(100, ceil(cents / 100) * 100)
            return Decimal(aligned)
        }.reduce(0, +)
    }

    private var totalBudget: Decimal {
        customTotalForCurrentMonth ?? heuristicTotalBudget
    }

    private var gaugeCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.accent)
        let used = NSDecimalNumber(decimal: vm.monthlyExpense).doubleValue
        let budget = NSDecimalNumber(decimal: totalBudget).doubleValue
        let fraction = budget > 0 ? used / budget : 0
        let pct = Int((min(1, max(0, fraction)) * 100).rounded())
        let detail = budget > 0
            ? "¥\(LieflatNumber.integer(used)) / ¥\(LieflatNumber.integer(budget))"
            : "暂无预算"
        return LieflatChartCard(eyebrow: "GAUGE ARC · 预算进度",
                                title: "这个月的预算用了多少",
                                subtitle: customTotalForCurrentMonth != nil
                                    ? "已使用自定义总预算 · 刻度逐格点亮"
                                    : "启发式预算：上月同分类 × 1.1，向上取整到 100",
                                palette: cardPalette) {
            VStack(spacing: 6) {
                LieflatGaugeArc(fraction: fraction,
                                valueText: "\(pct)",
                                label: "预算已用",
                                detail: detail,
                                palette: cardPalette,
                                replay: replayAll)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var heatCells: [LieflatHeatCell] {
        let cal = Calendar.current
        let days = vm.dailyExpenseInMonth.count
        let byDay = Dictionary(uniqueKeysWithValues: vm.dailyExpenseInMonth.map { ($0.id, NSDecimalNumber(decimal: $0.expense).doubleValue) })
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
                                subtitle: "一格 = 一天 · 越黑支出越高",
                                palette: cardPalette) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 0) {
                    ForEach(weekdayLabels, id: \.self) { label in
                        Text(label)
                            .font(LieflatFont.tick(9))
                            .foregroundStyle(cardPalette.inkTertiary)
                            .frame(maxWidth: .infinity)
                    }
                }
                LieflatHeatGrid(cells: heatCells, palette: cardPalette, replay: replayAll)
            }
        }
    }

    private var rankCard: some View {
        let cardPalette = LieflatPalette.forTemplate(.ordinal)
        let items = vm.expenseCategorySlices.sorted { $0.amount > $1.amount }.prefix(5).map { slice in
            LieflatRankItem(id: slice.id,
                            name: slice.name,
                            value: NSDecimalNumber(decimal: slice.amount).doubleValue)
        }
        return LieflatChartCard(eyebrow: "RANK TICKS · 分类排行",
                                title: "开销最大的几个分类",
                                subtitle: "一行一类 · 刻度从左往右读",
                                palette: cardPalette) {
            if items.isEmpty {
                chartEmpty("暂无分类排行")
            } else {
                LieflatRankTicks(items: Array(items), palette: cardPalette, replay: replayAll)
            }
        }
    }

    private func chartEmpty(_ text: String) -> some View {
        Text(text)
            .font(LieflatFont.small(12))
            .foregroundStyle(palette.inkTertiary)
            .frame(maxWidth: .infinity, minHeight: 96)
    }

    // MARK: - More reports

    private var moreReportsCard: some View {
        LieflatChartCard(eyebrow: "MORE REPORTS · 深入查看",
                         title: "更多分析",
                         subtitle: "沿用同一套数据与统计口径",
                         palette: palette) {
            VStack(spacing: 0) {
                reportRow(.main, "本月总览", "MONTHLY")
                reportDivider
                reportRow(.trend, "收支趋势", "TREND")
                reportDivider
                reportRow(.category, "分类明细", "CATEGORY")
                reportDivider
                reportRow(.hourly, "时段分布", "HOURLY")
                reportDivider
                reportRow(.year, "年度对比", "YEAR")
                reportDivider
                reportRow(.budget, "预算管理", "BUDGET")
                reportDivider
                reportRow(.billGroup, "分账分析", "BILL GROUP")
            }
        }
    }

    private var reportDivider: some View {
        Rectangle()
            .fill(palette.hairline)
            .frame(height: 1)
    }

    private func reportRow(_ dest: StatsAnalysisDestination, _ title: String, _ code: String) -> some View {
        NavigationLink(value: dest) {
            HStack(spacing: 10) {
                Text(title)
                    .font(LieflatFont.body(14))
                    .foregroundStyle(palette.ink)
                Spacer()
                Text(code)
                    .font(LieflatFont.tick(9))
                    .tracking(0.6)
                    .foregroundStyle(palette.inkTertiary)
                LieflatIcon(name: .add,
                            size: 13,
                            color: palette.inkSecondary,
                            hairColor: palette.glyphHair,
                            slotColor: palette.bg)
                    .rotationEffect(.degrees(45))
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Routing

    @ViewBuilder
    private func destinationView(_ dest: StatsAnalysisDestination) -> some View {
        switch dest {
        case .trend:     LieflatTrendReportView(month: vm.month)
        case .sankey:    StatsSankeyView(month: vm.month)
        case .wordcloud: StatsWordCloudView(month: vm.month)
        case .budget:    LieflatBudgetReportView(month: vm.month)
        case .main:      LieflatMonthOverviewView(month: vm.month)
        case .aa:        StatsAABalanceView(month: vm.month)
        case .category:  LieflatCategoryReportView(month: vm.month)
        case .year:      LieflatYearReportView(month: vm.month)
        case .hourly:    LieflatHourlyReportView(month: vm.month)
        case .summary:   BillsSummaryListView(showsTestSection: false)
        case .billGroup: LieflatBillGroupView(month: vm.month)
        }
    }
}
