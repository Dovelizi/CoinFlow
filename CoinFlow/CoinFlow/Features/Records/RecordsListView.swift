//  RecordsListView.swift
//  CoinFlow · M3.3
//
//  M3.3 升级：
//  - 布局切换器（List/Grid）已迁移到设置中（settings.records.list_layout）—— Stack 已废弃
//  - 行点击 → RecordDetailSheet（编辑）
//  - nav 右上 ⋯ 菜单 → 分类管理
//  - 整页统一一种布局，由 Settings 控制；仅保留 list / grid

import SwiftUI
import PhotosUI

/// `sheet(item:)` 需要 Identifiable；包一层以便驱动确认页 sheet。
/// M7-Fix20：id 使用 PhotoCaptureCoordinator.captureId（每次 handle 重置的 UUID），
/// sheet 会完整重建 → CaptureConfirmView 内部 OCR/LLM 流水线从头跑
private struct CaptureSession: Identifiable {
    let id: UUID
    let image: UIImage
}

struct RecordsListView: View {

    /// M7 [G2]：外部 coordinator（可选注入）；从 Home 进入时带上，以便消费 pendingAction
    @ObservedObject var coordinator: MainCoordinator

    @MainActor
    init(coordinator: MainCoordinator? = nil) {
        self.coordinator = coordinator ?? MainCoordinator()
    }

    @StateObject private var vm = RecordsListViewModel()
    @StateObject private var captureCoord = PhotoCaptureCoordinator()
    @EnvironmentObject private var tabBarVisibility: TabBarVisibility
    @State private var showNewRecord = false
    @State private var showVoice = false
    @State private var detailRecord: Record?
    @State private var showCategoryManager = false
    @State private var showSettings = false
    /// Menu 中"识别截图"触发的 PhotosPicker
    @State private var showCapturePicker = false
    /// 全页统一布局；onAppear 从 settings 读取
    @State private var currentLayout: RecordsLayout = .list
    /// M7 [01-2]：月份 popover 显隐
    @State private var showMonthPicker: Bool = false
    /// M7 [01-3]：搜索 inline 栏显隐（搜索内容在 vm.searchQuery）
    @State private var showSearchBar: Bool = false
    /// 待确认删除的记录（左滑触发；nil 表示无 pending）
    @State private var pendingDeleteRecord: Record?
    /// 路径 A：个人模式下点击未结算 AA 流水跳到该 AA 详情页。
    /// nil 表示无 pending；非 nil 时 NavigationStack push 详情页。
    @State private var pendingAAJumpDestination: AASplitListDestination?
    @FocusState private var searchFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var lieflatStore = LGAThemeStore.shared
    @State private var lieflatShown = false

    private var isLieflat: Bool { LGAThemeRuntime.isLieflat }
    private var palette: LieflatPalette { LieflatPalette.current }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemedBackgroundLayer(kind: .records)
                if isLieflat {
                    lieflatLayout
                } else {
                    VStack(spacing: 0) {
                        navBar
                        if showSearchBar {
                            searchBarInline
                                .transition(Motion.dropDown)
                        }
                        content
                    }
                }
            }
            // 真机性能修复：删除底层全屏 .blur(8)（与 sheet 的 .ultraThinMaterial 双重模糊导致掉帧）
            .navigationBarHidden(true)
            .enableInteractivePop()
            .navigationDestination(isPresented: $showCategoryManager) {
                CategoryListView()
            }
            .navigationDestination(isPresented: $showSettings) {
                SettingsView()
            }
            // 路径 A：未结算 AA 流水点击跳到对应 AA 详情页。
            // iOS 16 兼容：用 isPresented + 派生 Binding 包装 pendingAAJumpDestination。
            .navigationDestination(isPresented: Binding(
                get: { pendingAAJumpDestination != nil },
                set: { if !$0 { pendingAAJumpDestination = nil } }
            )) {
                if let dest = pendingAAJumpDestination {
                    AASplitDetailView(ledgerId: dest.ledgerId)
                } else {
                    EmptyView()
                }
            }
            .sheet(isPresented: $showNewRecord) {
                NewRecordModal(onSaved: { _ in
                    showNewRecord = false
                })
            }
            // M7-Fix15：改回 .sheet（录音已从长按改为点击切换，无需规避 sheet 下拉手势）
            .sheet(isPresented: $showVoice) {
                VoiceWizardContainerView()
            }
            .sheet(item: $detailRecord) { record in
                RecordDetailSheet(record: record)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(item: Binding(
                get: { captureCoord.sourceImage.map { CaptureSession(id: captureCoord.captureId, image: $0) } },
                set: { _ in captureCoord.reset() }
            )) { session in
                // M7-Fix20：截图 → CaptureConfirmView 内部跑 OCR + LLM
                CaptureConfirmView(
                    sourceImage: session.image,
                    scrollToBottom: true,
                    onSaved: { _ in captureCoord.reset() },
                    onRetake: {
                        captureCoord.retake()
                    }
                )
            }
            .onChange(of: captureCoord.pickerItem) { item in
                Task<Void, Never> { await captureCoord.handle(item: item) }
            }
            .photosPicker(isPresented: $showCapturePicker,
                          selection: $captureCoord.pickerItem,
                          matching: .images,
                          photoLibrary: .shared())
            // 月份选择器：复用统计页 StatsMonthPickerSheet（取消 / 选择月份 / 本月 + 年份滚轮 + 4×3 月份网格）
            .sheet(isPresented: $showMonthPicker) {
                StatsMonthPickerSheet(selected: vm.selectedYearMonth ?? .current) { picked in
                    vm.selectedYearMonth = picked
                }
                .presentationDetents([.height(380)])
                .presentationDragIndicator(.hidden)
            }
            .onAppear {
                consumePendingAction()
                loadLayoutFromSettings()
                if isLieflat { lieflatShown = true }
                #if DEBUG
                if ProcessInfo.processInfo.environment["COINFLOW_OPEN_RECORD_DETAIL"] == "1" {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                        if detailRecord == nil { detailRecord = vm.groups.flatMap(\.records).first }
                    }
                }
                #endif
            }
            .onChange(of: lieflatStore.lieflatSystem) { _ in
                lieflatShown = false
                DispatchQueue.main.async { lieflatShown = true }
            }
            .onChange(of: coordinator.pendingAction) { _ in
                consumePendingAction()
            }
            .alert("删除这笔流水？", isPresented: Binding(
                get: { pendingDeleteRecord != nil },
                set: { if !$0 { pendingDeleteRecord = nil } }
            ), presenting: pendingDeleteRecord) { record in
                Button("仅删除本地") {
                    vm.delete(record, localOnly: true)
                    pendingDeleteRecord = nil
                }
                Button("都删除（本地 + 云端）", role: .destructive) {
                    vm.delete(record, localOnly: false)
                    pendingDeleteRecord = nil
                }
            } message: { _ in
                Text("「仅删除本地」不会影响飞书多维表格中的记录；下次从飞书拉取时该记录会被重新同步到本地。")
            }
        }
    }

    /// 从 Settings 读取流水列表布局；用户在设置中切换后回到本页 onAppear 触发重读
    /// 旧版本可能存过已废弃的 "stack" 值；解析失败时保持默认 .list
    private func loadLayoutFromSettings() {
        let repo = SQLiteUserSettingsRepository.shared
        if let raw = repo.get(key: SettingsKey.recordsListLayout) {
            if let layout = RecordsLayout(rawValue: raw) {
                currentLayout = layout
            } else {
                // 旧 stack 值无效 → 清理为 list
                repo.set(key: SettingsKey.recordsListLayout,
                         value: RecordsLayout.list.rawValue)
                currentLayout = .list
            }
        }
    }

    /// M7 [G2]：消费 Home → Records 的入口意图
    private func consumePendingAction() {
        guard let action = coordinator.pendingAction else { return }
        switch action {
        case .photoPicker:
            coordinator.consume(.photoPicker)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                showCapturePicker = true
            }
        case .voiceRecord:
            coordinator.consume(.voiceRecord)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                showVoice = true
            }
        case .newManualRecord:
            coordinator.consume(.newManualRecord)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                showNewRecord = true
            }
        }
    }

    // MARK: - Nav Bar
    //
    // 重构：与统计页（StatsHubView）月份选择体验对齐
    // - 左：加号 Menu（点击新建，长按出 Menu：手动/语音/截图/分类管理/设置）
    // - 中：双行标题「{month} 月」+ 「月收支记录」点击触发底部 sheet（StatsMonthPickerSheet）
    // - 右：搜索 toggle
    private var navBar: some View {
        ZStack {
            // 中央：月份 chip
            HStack(spacing: NotionTheme.space3) {
                // 月份 chip：点击弹出月份选择 sheet
                Button {
                    Haptics.tap()
                    showSearchBar = false
                    showMonthPicker = true
                } label: {
                    HStack(spacing: 6) {
                        Text(navTitleText)
                            .font(NotionFont.bodyBold())
                            .foregroundStyle(Color.inkPrimary)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Color.inkTertiary)
                    }
                    .padding(.horizontal, NotionTheme.space5)
                    .padding(.vertical, 8)
                    .background(
                        Capsule(style: .continuous)
                            .fill(Color.hoverBg)
                    )
                    .contentShape(Capsule())
                }
                .buttonStyle(.pressableSoft)
                .accessibilityLabel("切换月份，当前 \(navTitleText)")
                .accessibilityHint("双击选择其他月份")
            }
            .frame(maxWidth: .infinity, alignment: .center)

            // 左：加号 Menu（原右上角）
            //
            // Fix: 扁平化层级——直接挂在 ZStack 上，避免 HStack 嵌套与 Menu(primaryAction:)
            // 的内部 _UIReparentingView 在 UIHostingController.view 上引发布局警告。
            Menu {
                Button {
                    showNewRecord = true
                } label: {
                    Label("手动新建", systemImage: "plus")
                }
                Button {
                    showVoice = true
                } label: {
                    Label("语音记账", systemImage: "mic.fill")
                }
                Button {
                    // 截图识别 → PhotosPicker；通过 captureCoord.pickerItem 触发
                    // 这里不能直接弹 PhotosPicker（需要 SwiftUI 修饰符），通过设置 flag 让 .photosPicker 拉起
                    showCapturePicker = true
                } label: {
                    Label("识别截图", systemImage: "doc.text.viewfinder")
                }
                Divider()
                Button {
                    showCategoryManager = true
                } label: {
                    Label("分类管理", systemImage: "folder")
                }
                Button {
                    showSettings = true
                } label: {
                    Label("设置", systemImage: "gearshape")
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(Color.inkPrimary)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: NotionTheme.radiusMD,
                                         style: .continuous)
                            .fill(Color.hoverBg)
                    )
            } primaryAction: {
                showNewRecord = true
            }
            .menuOrder(.fixed)
            .accessibilityLabel("新建（长按显示更多）")
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, NotionTheme.space5)

            // 右：搜索 toggle
            Button {
                Haptics.tap()
                withAnimation(Motion.smooth) {
                    showSearchBar.toggle()
                    if showSearchBar {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            searchFocused = true
                        }
                    } else {
                        searchFocused = false
                        vm.searchQuery = ""
                    }
                }
            } label: {
                Image(systemName: showSearchBar ? "xmark" : "magnifyingglass")
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(Color.inkPrimary)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: NotionTheme.radiusMD,
                                         style: .continuous)
                            .fill(showSearchBar ? Color.hoverBgStrong : Color.hoverBg)
                            .animation(Motion.snap, value: showSearchBar)
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.pressableIcon)
            .accessibilityLabel(showSearchBar ? "关闭搜索" : "搜索流水")
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.trailing, NotionTheme.space5)
        }
        .frame(height: NotionTheme.topbarHeight)
        .background(Color.appCanvas)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.divider)
                .frame(height: NotionTheme.borderWidth)
        }
    }

    /// M7-Fix2：当前月份筛选展示文本（"5 月"）
    private var navTitleText: String {
        if let ym = vm.selectedYearMonth {
            return "\(ym.month) 月"
        }
        return "全部"
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        if let err = vm.loadError {
            errorView(err)
        } else if vm.groups.isEmpty {
            EmptyRecordsView()
        } else {
            list
        }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: NotionTheme.space6, pinnedViews: []) {
                // 滚动方向探针（0 高度，供 TabBarVisibility 读取偏移）
                Color.clear.frame(height: 0).tabBarScrollAnchor()
                InlineStatsBar(expense: vm.totalExpense, income: vm.totalIncome)
                    .padding(.horizontal, NotionTheme.space5)
                    .padding(.top, NotionTheme.space4)

                ForEach(vm.groups) { group in
                    section(for: group)
                }
            }
            .padding(.bottom, 100)
        }
        .trackScrollForTabBar(tabBarVisibility)
    }

    private func section(for group: DayGroup) -> some View {
        let net = vm.dayNet(for: group)

        return VStack(alignment: .leading, spacing: NotionTheme.space4) {
            // 段头：左 H3 文案 + 当日合计（LayoutSwitcher 已迁至设置页）
            HStack(spacing: NotionTheme.space4) {
                Text(group.headerText)
                    .font(NotionFont.h3())
                    .foregroundStyle(Color.inkPrimary)
                Spacer()
                Text(daySummaryText(net))
                    .font(NotionFont.amount(size: 13))
                    .foregroundStyle(Color.inkTertiary)
            }
            .padding(.horizontal, NotionTheme.space5)

            // 内容区按全局布局渲染（Settings 控制）
            switch currentLayout {
            case .list:
                listContent(for: group)
            case .grid:
                RecordGridView(
                    records: group.records,
                    categoryLookup: { vm.category(for: $0) },
                    onTap: { detailRecord = $0 }
                )
            }
        }
    }

    private func listContent(for group: DayGroup) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(group.records.enumerated()), id: \.element.id) { idx, record in
                RecordRow(
                    record: record,
                    category: vm.category(for: record),
                    aaBadge: vm.aaInfo(for: record)
                )
                    .contentShape(Rectangle())
                    .background(
                        // 行级按下反馈：仅高亮背景，不缩放（避免相邻 cell 抖动）
                        Color.clear
                    )
                    .onTapGesture {
                        Haptics.tap()
                        // 占位流水点击策略：
                        // - 结算中（.settlingPlaceholder）：金额还在变，直接跳 AA 详情页继续配置；
                        // - 已结算（.settledPlaceholder）：当成"真实分账流水"对待，走 RecordDetailSheet。
                        //   sheet 内 AASettlementLinkSection 会渲染一行"AA 分账详情 → "供二跳。
                        // - 普通流水：走 RecordDetailSheet。
                        if let badge = vm.aaInfo(for: record) {
                            switch badge {
                            case .settlingPlaceholder(let ledgerId, _):
                                pendingAAJumpDestination = AASplitListDestination(
                                    ledgerId: ledgerId
                                )
                            case .settledPlaceholder:
                                detailRecord = record
                            }
                        } else {
                            detailRecord = record
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        // AA 占位流水（aaSettlementId 非空）只读：不允许手动删除，
                        // 其生命周期跟随 AA 账本——删除 AA 账本时会联动软删占位流水。
                        if (record.aaSettlementId ?? "").isEmpty {
                            Button(role: .destructive) {
                                pendingDeleteRecord = record
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                    }
                    // M7 [01-6]：leading swipe → AA 结算（V2 真开放；当前显示"即将上线"）
                    .swipeActions(edge: .leading, allowsFullSwipe: false) {
                        Button {
                            // V2：打开 AA 结算 sheet
                        } label: {
                            Label("AA", systemImage: "person.2")
                        }
                        .tint(Color.accentBlue)
                    }
                if idx < group.records.count - 1 {
                    Divider()
                        .background(Color.divider)
                        .padding(.leading, NotionTheme.space5 + 32 + NotionTheme.space5)
                }
            }
        }
        .cardSurface(cornerRadius: 14)
        .padding(.horizontal, NotionTheme.space5)
    }

    // MARK: - Lieflat Mono · 账单

    private var lieflatLayout: some View {
        VStack(spacing: 0) {
            lieflatHeader
            if showSearchBar {
                lieflatSearchBar
                    .transition(Motion.dropDown)
            }
            if let err = vm.loadError {
                lieflatErrorView(err)
            } else if vm.groups.isEmpty {
                lieflatEmptyView
            } else {
                lieflatList
            }
        }
    }

    private var lieflatHeader: some View {
        let p = palette
        let monthCode = vm.selectedYearMonth.map { String(format: "%04d.%02d", $0.year, $0.month) } ?? "ALL"
        return VStack(alignment: .leading, spacing: 8) {
            Text("LEDGER · \(monthCode)")
                .font(LieflatFont.eyebrow(9.5))
                .tracking(1.4)
                .foregroundStyle(p.inkTertiary)
            HStack(alignment: .center, spacing: 10) {
                Text("账单")
                    .font(LieflatFont.display(30))
                    .foregroundStyle(p.ink)
                Button {
                    Haptics.tap()
                    showSearchBar = false
                    showMonthPicker = true
                } label: {
                    HStack(spacing: 5) {
                        Text(navTitleText)
                            .font(LieflatFont.micro(11))
                        Text("▾")
                            .font(LieflatFont.tick(8))
                    }
                    .foregroundStyle(p.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .overlay(Capsule().stroke(p.hairline, lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("切换月份，当前 \(navTitleText)")
                Spacer()
                Menu {
                    Button { showNewRecord = true } label: { Label("手动新建", systemImage: "plus") }
                    Button { showVoice = true } label: { Label("语音记账", systemImage: "mic.fill") }
                    Button { showCapturePicker = true } label: { Label("识别截图", systemImage: "doc.text.viewfinder") }
                    Divider()
                    Button { showCategoryManager = true } label: { Label("分类管理", systemImage: "folder") }
                    Button { showSettings = true } label: { Label("设置", systemImage: "gearshape") }
                } label: {
                    LieflatIcon(name: .add, size: 20, color: p.ink, hairColor: p.inkSecondary)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                } primaryAction: {
                    showNewRecord = true
                }
                .menuOrder(.fixed)
                .accessibilityLabel("新建（长按显示更多）")
                Button {
                    Haptics.tap()
                    withAnimation(LieflatMotion.quarticOut(duration: 0.45)) {
                        showSearchBar.toggle()
                        if showSearchBar {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { searchFocused = true }
                        } else {
                            searchFocused = false
                            vm.searchQuery = ""
                        }
                    }
                } label: {
                    if showSearchBar {
                        Text("取消").font(LieflatFont.micro(11)).foregroundStyle(p.ink)
                            .frame(height: 32)
                    } else {
                        LieflatIcon(name: .search, size: 20, color: p.ink, hairColor: p.inkTertiary)
                            .frame(width: 32, height: 32)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showSearchBar ? "关闭搜索" : "搜索流水")
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 10)
    }

    private var lieflatSearchBar: some View {
        let p = palette
        return HStack(spacing: 8) {
            LieflatIcon(name: .search, size: 16, color: p.inkTertiary, hairColor: p.inkFaint)
            TextField("搜索备注、金额、分类…", text: $vm.searchQuery)
                .font(LieflatFont.bodyRegular(14))
                .foregroundStyle(p.ink)
                .focused($searchFocused)
                .submitLabel(.done)
                .onSubmit { searchFocused = false }
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            if !vm.searchQuery.isEmpty {
                Button {
                    Haptics.tap()
                    vm.searchQuery = ""
                } label: {
                    Text("清除")
                        .font(LieflatFont.micro(10))
                        .foregroundStyle(p.inkSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 9)
        .background(p.bg)
        .overlay(alignment: .bottom) {
            Rectangle().fill(p.hairline).frame(height: 1)
        }
    }

    private var lieflatList: some View {
        let p = palette
        return ScrollView {
            LazyVStack(spacing: 18) {
                Color.clear.frame(height: 0).tabBarScrollAnchor()
                lieflatSummaryStrip
                ForEach(Array(vm.groups.enumerated()), id: \.element.id) { idx, group in
                    lieflatSection(group, index: idx)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
            .padding(.bottom, 104)
            .opacity(lieflatShown ? 1 : 0)
            .offset(y: lieflatShown ? 0 : 8)
            .animation(LieflatMotion.reveal(reduceMotion, duration: 0.65), value: lieflatShown)
        }
        .scrollIndicators(.hidden)
        .trackScrollForTabBar(tabBarVisibility)
    }

    private var lieflatSummaryStrip: some View {
        let p = palette
        let net = vm.balance
        let netText = (net > 0 ? "+" : net < 0 ? "−" : "") + "¥" + AmountFormatter.display(net < 0 ? -net : net)
        return HStack(spacing: 0) {
            lieflatTile("支出", "−¥" + AmountFormatter.display(vm.totalExpense))
            Rectangle().fill(p.hairline).frame(width: 1, height: 30)
            lieflatTile("收入", "+¥" + AmountFormatter.display(vm.totalIncome))
            Rectangle().fill(p.hairline).frame(width: 1, height: 30)
            lieflatTile("结余", netText)
        }
        .padding(.vertical, 12)
        .overlay(alignment: .top) { Rectangle().fill(p.hairline).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(p.hairline).frame(height: 1) }
    }

    private func lieflatTile(_ label: String, _ value: String) -> some View {
        let p = palette
        return VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(LieflatFont.eyebrow(9))
                .foregroundStyle(p.inkTertiary)
            Text(value)
                .font(LieflatFont.number(16))
                .foregroundStyle(p.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 4)
    }

    private func lieflatSection(_ group: DayGroup, index: Int) -> some View {
        let p = palette
        let net = vm.dayNet(for: group)
        let netText = (net > 0 ? "+" : net < 0 ? "−" : "") + "¥" + AmountFormatter.display(net < 0 ? -net : net)
        let delay = LieflatMotion.staggerDelay(index, step: 0.075, max: 8)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(group.headerText)
                    .font(LieflatFont.headline(13.5))
                    .foregroundStyle(p.ink)
                Spacer()
                Text(netText)
                    .font(LieflatFont.number(11, weight: .medium))
                    .foregroundStyle(p.inkSecondary)
            }
            .padding(.horizontal, 4)
            VStack(spacing: 0) {
                ForEach(Array(group.records.enumerated()), id: \.element.id) { idx, record in
                    lieflatRow(record)
                    if idx < group.records.count - 1 {
                        Rectangle().fill(p.hairline).frame(height: 1).padding(.leading, 40)
                    }
                }
            }
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(p.card))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(p.hairline, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .opacity(lieflatShown ? 1 : 0)
        .offset(y: lieflatShown ? 0 : 10)
        .animation(LieflatMotion.reveal(reduceMotion, delay: delay, duration: 0.7), value: lieflatShown)
    }

    private func lieflatRow(_ record: Record) -> some View {
        let p = palette
        let category = vm.category(for: record)
        let kind = category?.kind ?? .expense
        let badge = vm.aaInfo(for: record)
        return Button {
            lieflatHandleTap(record)
        } label: {
            HStack(spacing: 12) {
                LieflatIcon(
                    name: .category(systemName: category?.icon ?? ""),
                    size: 20,
                    color: p.glyph,
                    hairColor: p.faint
                )
                .frame(width: 28, height: 28)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(category?.name ?? "—")
                            .font(LieflatFont.headline(14))
                            .foregroundStyle(p.ink)
                        if let badge {
                            Text(lieflatBadgeText(badge))
                                .font(LieflatFont.eyebrow(8))
                                .foregroundStyle(p.inkTertiary)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .overlay(Capsule().stroke(p.hairline, lineWidth: 1))
                        }
                    }
                    Text(lieflatDetailText(record))
                        .font(LieflatFont.small(10.5))
                        .foregroundStyle(p.inkTertiary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Text((kind == .income ? "+" : "−") + "¥" + AmountFormatter.display(record.amount))
                    .font(LieflatFont.number(15))
                    .foregroundStyle(p.ink)
                    .lineLimit(1)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if (record.aaSettlementId ?? "").isEmpty {
                Button(role: .destructive) {
                    pendingDeleteRecord = record
                } label: {
                    Label("删除", systemImage: "trash")
                }
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button {
            } label: {
                Label("AA", systemImage: "person.2")
            }
            .tint(Color.accentBlue)
        }
    }

    private func lieflatHandleTap(_ record: Record) {
        Haptics.tap()
        if let badge = vm.aaInfo(for: record) {
            switch badge {
            case .settlingPlaceholder(let ledgerId, _):
                pendingAAJumpDestination = AASplitListDestination(ledgerId: ledgerId)
            case .settledPlaceholder:
                detailRecord = record
            }
        } else {
            detailRecord = record
        }
    }

    private func lieflatBadgeText(_ badge: RecordAABadge) -> String {
        switch badge {
        case .settlingPlaceholder: return "AA 结算中"
        case .settledPlaceholder: return "AA 已结算"
        }
    }

    private func lieflatDetailText(_ record: Record) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        let time = f.string(from: record.occurredAt)
        let source: String
        switch record.source {
        case .manual: source = "手动"
        case .ocrVision, .ocrAPI, .ocrLLM: source = "截图"
        case .voiceLocal, .voiceCloud: source = "语音"
        case .ai: source = "AI"
        }
        let note = (record.note ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return note.isEmpty ? "\(time) · \(source)" : "\(time) · \(source) · \(note)"
    }

    private var lieflatEmptyView: some View {
        let p = palette
        return VStack(spacing: 10) {
            Spacer()
            LieflatIcon(name: .records, size: 38, color: p.inkTertiary, hairColor: p.inkFaint)
            Text("还没有任何记录")
                .font(LieflatFont.headline(15))
                .foregroundStyle(p.ink)
            Text("点击右上角 + 记一笔，或使用首页截图 / 语音记账")
                .font(LieflatFont.small(12))
                .foregroundStyle(p.inkTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func lieflatErrorView(_ msg: String) -> some View {
        let p = palette
        return VStack(spacing: 10) {
            Spacer()
            LieflatIcon(name: .other, size: 28, color: p.inkTertiary, hairColor: p.inkFaint)
            Text("加载失败")
                .font(LieflatFont.headline(15))
                .foregroundStyle(p.ink)
            Text(msg)
                .font(LieflatFont.small(11))
                .foregroundStyle(p.inkTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
            Button {
                vm.reload()
            } label: {
                Text("重试")
                    .font(LieflatFont.micro(11))
                    .foregroundStyle(p.ink)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .overlay(Capsule().stroke(p.ink, lineWidth: 1))
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorView(_ msg: String) -> some View {
        VStack(spacing: NotionTheme.space5) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 28))
                .foregroundStyle(Color.inkTertiary)
            Text("加载失败")
                .font(NotionFont.h3())
                .foregroundStyle(Color.inkPrimary)
            Text(msg)
                .font(NotionFont.small())
                .foregroundStyle(Color.inkTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, NotionTheme.space7)
            Button("重试") { vm.reload() }
                .font(NotionFont.body())
                .foregroundStyle(Color.accentBlue)
                .buttonStyle(.pressable)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - M7 [01-3] Inline search bar

    private var searchBarInline: some View {
        HStack(spacing: NotionTheme.space3) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(Color.inkTertiary)
            // M7-Fix2：绑定到 vm.searchQuery，didSet 触发 reload
            TextField("搜索备注、金额、分类…", text: $vm.searchQuery)
                .font(NotionFont.body())
                .foregroundStyle(Color.inkPrimary)
                .focused($searchFocused)
                .submitLabel(.done)
                .onSubmit { searchFocused = false }
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            if !vm.searchQuery.isEmpty {
                Button {
                    Haptics.tap()
                    vm.searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.inkTertiary)
                }
                .buttonStyle(.pressableIcon)
                .accessibilityLabel("清除搜索关键词")
            }
        }
        .padding(.horizontal, NotionTheme.space4)
        .frame(height: 40)
        .background(
            RoundedRectangle(cornerRadius: NotionTheme.radiusMD, style: .continuous)
                .fill(Color.hoverBg)
        )
        .padding(.horizontal, NotionTheme.space5)
        .padding(.vertical, NotionTheme.space3)
        .background(Color.appCanvas)
    }

    /// 段头右侧"¥xxx 当日合计"文案。按用户规范去掉正负号，方向由 daySummaryColor 表达。
    private func daySummaryText(_ net: Decimal) -> String {
        "¥" + AmountFormatter.display(net < 0 ? -net : net)
    }

    /// 当日净额颜色：支出多(net<0) = 红，收入多(net>0) = 绿，持平 = 灰。
    private func daySummaryColor(_ net: Decimal) -> Color {
        if net > 0 { return DirectionColor.amountForeground(kind: .income) }
        if net < 0 { return DirectionColor.amountForeground(kind: .expense) }
        return Color.inkTertiary
    }
}

extension Record {}
// 注：Record 已在 Data/Models/Record.swift 中实现 Identifiable；此处空 extension
// 仅作为「本视图依赖 Record.id 用作 sheet(item:)」的文档锚点，无运行时效应。

#if DEBUG
#Preview {
    RecordsListView(coordinator: MainCoordinator())
        .preferredColorScheme(.dark)
}
#endif
