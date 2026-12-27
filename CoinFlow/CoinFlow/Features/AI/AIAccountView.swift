//  AIAccountView.swift
//  CoinFlow
//
//  Lieflat Mono · 「AI 记账」Tab
//  默认展示可一键发送的账单分析卡片；下方是可连续对话的文本输入区。

import SwiftUI
import UIKit

struct AIAccountView: View {
    @StateObject private var vm = AIAccountViewModel()
    @StateObject private var voice = AIVoiceInputController()
    @ObservedObject private var registry = DeepSeekModelRegistry.shared
    @EnvironmentObject private var tabBarVisibility: TabBarVisibility

    @FocusState private var inputFocused: Bool
    @State private var keyboardVisible = false
    @State private var isEditingInput = false

    private var palette: LieflatPalette { LieflatPalette.current }

    private var canSend: Bool {
        !vm.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !vm.isSending
    }

    var body: some View {
        ZStack {
            ThemedBackgroundLayer(kind: .stats)
            VStack(spacing: 0) {
                masthead
                Divider().overlay(palette.hairline)
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            if vm.messages.isEmpty {
                                welcomeSection
                                promptCardsSection
                                samplePrompts
                            } else {
                                conversation
                                if vm.isSending { typingCard.id("typing") }
                            }
                            Color.clear.frame(height: 1).id("ai-bottom")
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 16)
                        .padding(.bottom, 24)
                    }
                    .scrollIndicators(.hidden)
                    .scrollDismissesKeyboard(.interactively)
                    .trackScrollForTabBar(tabBarVisibility)
                    .onChange(of: vm.messages.count) { _ in
                        scrollToBottom(proxy)
                    }
                    .onChange(of: vm.isSending) { _ in
                        scrollToBottom(proxy)
                    }
                }
                composer
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardVisible = false
        }
        .task {
            vm.refreshModelTitle()
            _ = await registry.refresh()
            vm.refreshModelTitle()
            voice.onResult = { text in
                inputFocused = false
                dismissKeyboard()
                isEditingInput = false
                vm.send(text)
            }
            #if DEBUG
            if let preview = ProcessInfo.processInfo.environment["COINFLOW_AI_VOICE_PREVIEW"], !preview.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    switch preview {
                    case "recording": voice.debugPreview(phase: .recording)
                    case "transcribing": voice.debugPreview(phase: .transcribing, level: 0)
                    case "preparing": voice.debugPreview(phase: .preparing, level: 0)
                    default: break
                    }
                }
            }
            if ProcessInfo.processInfo.environment["COINFLOW_AI_VOICE_DEMO"] == "1" {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    beginVoiceInput()
                }
            }
            if let prompt = ProcessInfo.processInfo.environment["COINFLOW_AI_PROMPT"], !prompt.isEmpty, vm.messages.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    vm.send(prompt)
                    let env = ProcessInfo.processInfo.environment
                    if env["COINFLOW_AI_AUTO_CONFIRM"] == "1" {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                            if let pending = vm.messages.last(where: { $0.billDecision == .pending }) {
                                vm.confirmBills(messageID: pending.id)
                            }
                        }
                    } else if env["COINFLOW_AI_AUTO_CANCEL"] == "1" {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                            if let pending = vm.messages.last(where: { $0.billDecision == .pending }) {
                                vm.cancelBills(messageID: pending.id)
                            }
                        }
                    }
                }
            }
            #endif
        }
        .onDisappear {
            voice.cancel()
            voice.onResult = nil
        }
        .onChange(of: registry.selectedModelID) { _ in
            vm.refreshModelTitle()
        }
        .onChange(of: isEditingInput) { editing in
            guard editing else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                inputFocused = true
            }
        }
        .onChange(of: inputFocused) { focused in
            if !focused {
                isEditingInput = false
            }
        }
        .overlay {
            if voice.isActive {
                AIVoiceInputOverlay(voice: voice, palette: palette)
                    .transition(.opacity)
                    .zIndex(20)
            }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            withAnimation(LieflatMotion.quarticOut(duration: 0.35)) {
                proxy.scrollTo("ai-bottom", anchor: .bottom)
            }
        }
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                       to: nil, from: nil, for: nil)
    }

    private func sendInput() {
        guard canSend else { return }
        inputFocused = false
        dismissKeyboard()
        isEditingInput = false
        vm.send()
    }

    private func beginVoiceInput() {
        guard !voice.isActive else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        inputFocused = false
        dismissKeyboard()
        isEditingInput = false
        voice.begin()
    }

    // MARK: - Masthead

    private var masthead: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("AI ACCOUNTING · 对话记账")
                    .font(LieflatFont.eyebrow(10))
                    .tracking(1.6)
                    .foregroundStyle(palette.inkTertiary)
                Spacer()
                Text(Date(), format: .dateTime.year().month(.twoDigits))
                    .font(LieflatFont.tick(10))
                    .foregroundStyle(palette.inkFaint)
            }
            HStack(alignment: .center, spacing: 10) {
                Text("AI 记账")
                    .font(LieflatFont.display(28))
                    .foregroundStyle(palette.ink)
                Spacer(minLength: 8)
                modelPill
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(palette.bg)
    }

    private var modelPill: some View {
        Button {
            inputFocused = false
            Task {
                _ = await registry.refresh()
                vm.refreshModelTitle()
            }
        } label: {
            HStack(spacing: 6) {
                if registry.isLoading {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(palette.ink)
                } else {
                    Circle()
                        .fill(palette.data)
                        .frame(width: 6, height: 6)
                }
                Text("DEEPSEEK · \(vm.modelTitle)")
                    .font(LieflatFont.tick(10))
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                LieflatIcon(name: .sync, size: 11, color: palette.inkTertiary, hairColor: palette.inkFaint)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(
                Capsule(style: .continuous).fill(palette.bg)
            )
            .overlay(
                Capsule(style: .continuous).strokeBorder(palette.hairline, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("刷新 DeepSeek 模型，当前 \(vm.modelTitle)")
    }

    // MARK: - Empty state

    private var welcomeSection: some View {
        HStack(alignment: .top, spacing: 12) {
            LieflatIcon(name: .ai, size: 26, color: palette.ink, hairColor: palette.inkTertiary)
                .frame(width: 48, height: 48)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous).fill(palette.chipFill)
                )
            VStack(alignment: .leading, spacing: 4) {
                Text("你好，我是 CoinFlow AI 记账")
                    .font(LieflatFont.headline(16))
                    .foregroundStyle(palette.ink)
                Text("一句话就能记账，也能帮你读懂每一笔收支。")
                    .font(LieflatFont.small(12))
                    .foregroundStyle(palette.inkTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    private var promptCardsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("快捷分析")
                    .font(LieflatFont.eyebrow(10))
                    .tracking(1.5)
                    .foregroundStyle(palette.inkTertiary)
                Spacer()
                Text("\(AIAgentStyle.cardCount) 个入口")
                    .font(LieflatFont.tick(10))
                    .foregroundStyle(palette.inkFaint)
            }
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                spacing: 12
            ) {
                ForEach(AIAccountViewModel.promptCards) { card in
                    promptCard(card)
                }
            }
        }
    }

    private func promptCard(_ card: AIAccountViewModel.PromptCard) -> some View {
        Button {
            inputFocused = false
            vm.send(card.prompt)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    LieflatIcon(name: card.icon, size: 19, color: palette.ink, hairColor: palette.inkSecondary)
                        .frame(width: 34, height: 34)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(palette.chipFill)
                        )
                    Spacer()
                    LieflatIcon(name: .chevron, size: 13, color: palette.inkFaint, hairColor: palette.inkFaint)
                }
                Spacer().frame(height: 14)
                Text(card.title)
                    .font(LieflatFont.headline(14))
                    .foregroundStyle(palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(card.subtitle)
                    .font(LieflatFont.small(11))
                    .foregroundStyle(palette.inkTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.top, 3)
                Spacer().frame(height: 12)
                HStack {
                    Text(card.tag)
                        .font(LieflatFont.tick(9))
                        .tracking(1.1)
                        .foregroundStyle(palette.inkFaint)
                    Spacer()
                    Text("发送")
                        .font(LieflatFont.tick(9))
                        .foregroundStyle(palette.inkSecondary)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 148, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(vm.isSending)
    }

    private var samplePrompts: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("试试这样说")
                .font(LieflatFont.eyebrow(10))
                .tracking(1.5)
                .foregroundStyle(palette.inkTertiary)
            sampleRow(
                text: "记一笔：午饭 35，打车 26，收到红包 200",
                prompt: "记一笔：午饭 35，打车 26，收到红包 200"
            )
            sampleRow(
                text: "我今天吃饭花了多少，看电影花了多少，收到多少红包？",
                prompt: "我今天吃饭花了多少，看电影花了多少，收到多少红包？"
            )
        }
    }

    private func sampleRow(text: String, prompt: String) -> some View {
        Button {
            inputFocused = false
            vm.send(prompt)
        } label: {
            HStack(spacing: 10) {
                Text("“")
                    .font(LieflatFont.display(18))
                    .foregroundStyle(palette.inkFaint)
                Text(text)
                    .font(LieflatFont.small(12))
                    .foregroundStyle(palette.inkSecondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                LieflatIcon(name: .send, size: 13, color: palette.inkTertiary, hairColor: palette.inkFaint)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(vm.isSending)
    }

    // MARK: - Conversation

    private var conversation: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(vm.messages) { message in
                if message.role == .user {
                    userBubble(message)
                } else {
                    assistantCard(message)
                }
            }
        }
    }

    private func userBubble(_ message: AIChatMessage) -> some View {
        HStack {
            Spacer(minLength: 44)
            Text(message.text)
                .font(LieflatFont.bodyRegular(14))
                .foregroundStyle(palette.onInverse)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous).fill(palette.inverseFill)
                )
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func assistantCard(_ message: AIChatMessage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                LieflatIcon(name: message.isError ? .warning : .ai,
                            size: 14,
                            color: palette.ink,
                            hairColor: palette.inkTertiary)
                Text("AI 记账")
                    .font(LieflatFont.eyebrow(10))
                    .tracking(1.2)
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text(message.createdAt, format: .dateTime.hour().minute())
                    .font(LieflatFont.tick(9))
                    .foregroundStyle(palette.inkFaint)
            }
            Text(message.text)
                .font(LieflatFont.bodyRegular(14))
                .foregroundStyle(palette.ink)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            if let report = message.report, !report.isEmpty {
                Divider().overlay(palette.hairline)
                AIAnalysisReportView(report: report, palette: palette)
            }

            if message.billDecision == .pending && !message.pendingBills.isEmpty {
                Divider().overlay(palette.hairline)
                pendingBillsSection(message)
            } else if message.billDecision == .confirmed && !message.createdBills.isEmpty {
                Divider().overlay(palette.hairline)
                VStack(alignment: .leading, spacing: 9) {
                    Text("已写入账单 · \(message.createdBills.count) 笔")
                        .font(LieflatFont.eyebrow(10))
                        .tracking(1.1)
                        .foregroundStyle(palette.inkTertiary)
                    ForEach(message.createdBills) { bill in
                        createdBillRow(bill)
                    }
                }
            } else if message.billDecision == .cancelled {
                Divider().overlay(palette.hairline)
                HStack(spacing: 8) {
                    Text("×")
                        .font(LieflatFont.headline(14))
                        .foregroundStyle(palette.inkTertiary)
                    Text("已取消，未写入账单")
                        .font(LieflatFont.small(12))
                        .foregroundStyle(palette.inkTertiary)
                    Spacer()
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous).fill(palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(message.isError ? palette.hairlineStrong : palette.hairline, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func pendingBillsSection(_ message: AIChatMessage) -> some View {
        let selectedCount = message.selectedBillIndices.count
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("待确认入账 · \(message.pendingBills.count) 笔")
                    .font(LieflatFont.eyebrow(10))
                    .tracking(1.1)
                    .foregroundStyle(palette.inkTertiary)
                Spacer()
                Text("点选流水可取消勾选")
                    .font(LieflatFont.micro(10))
                    .foregroundStyle(palette.inkFaint)
            }
            VStack(spacing: 0) {
                ForEach(Array(message.pendingBills.enumerated()), id: \.offset) { index, bill in
                    let isSelected = message.selectedBillIndices.contains(index)
                    Button {
                        vm.toggleBillSelection(messageID: message.id, index: index)
                    } label: {
                        HStack(spacing: 10) {
                            LieflatIcon(name: .check,
                                        size: 11,
                                        color: isSelected ? palette.onInverse : palette.inkFaint,
                                        hairColor: isSelected ? palette.onInverse.opacity(0.7) : palette.inkFaint)
                                .frame(width: 22, height: 22)
                                .background(
                                    Circle().fill(isSelected ? palette.inverseFill : Color.clear)
                                )
                                .overlay(
                                    Circle().strokeBorder(isSelected ? Color.clear : palette.hairlineStrong, lineWidth: 1)
                                )
                            VStack(alignment: .leading, spacing: 1) {
                                Text(bill.categoryName)
                                    .font(LieflatFont.small(13))
                                    .foregroundStyle(isSelected ? palette.ink : palette.inkTertiary)
                                Text(pendingBillSubtitle(bill))
                                    .font(LieflatFont.micro(10))
                                    .foregroundStyle(palette.inkFaint)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 8)
                            Text((bill.isIncome ? "+" : "-") + "¥" + AmountFormatter.display(bill.amount))
                                .font(LieflatFont.number(13, weight: .semibold))
                                .foregroundStyle(isSelected ? palette.ink : palette.inkFaint)
                        }
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if index < message.pendingBills.count - 1 {
                        Divider().overlay(palette.hairline)
                    }
                }
            }
            HStack(spacing: 10) {
                Button {
                    vm.cancelBills(messageID: message.id)
                } label: {
                    Text("取消")
                        .font(LieflatFont.small(12))
                        .foregroundStyle(palette.inkSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(
                            Capsule(style: .continuous).fill(palette.bg)
                        )
                        .overlay(
                            Capsule(style: .continuous).strokeBorder(palette.hairline, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                Button {
                    vm.confirmBills(messageID: message.id)
                } label: {
                    Text("确认记录 \(selectedCount) 笔")
                        .font(LieflatFont.small(12))
                        .foregroundStyle(selectedCount > 0 ? palette.onInverse : palette.inkFaint)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(
                            Capsule(style: .continuous)
                                .fill(selectedCount > 0 ? palette.inverseFill : palette.chipFill)
                        )
                }
                .buttonStyle(.plain)
                .disabled(selectedCount == 0)
            }
            .padding(.top, 2)
        }
    }

    private func pendingBillSubtitle(_ bill: AIParsedBill) -> String {
        let time = bill.occurredAt.formatted(.dateTime.month().day().hour().minute())
        if let note = bill.note, !note.isEmpty {
            return "\(note) · \(time)"
        }
        return "\(bill.isIncome ? "收入" : "支出") · \(time)"
    }

    private func createdBillRow(_ bill: AICreatedBill) -> some View {
        HStack(spacing: 10) {
            LieflatIcon(name: .check, size: 12, color: palette.ink, hairColor: palette.inkTertiary)
                .frame(width: 24, height: 24)
                .background(Circle().fill(palette.chipFill))
            VStack(alignment: .leading, spacing: 1) {
                Text(bill.categoryName)
                    .font(LieflatFont.small(13))
                    .foregroundStyle(palette.ink)
                if let note = bill.note, !note.isEmpty {
                    Text(note)
                        .font(LieflatFont.micro(10))
                        .foregroundStyle(palette.inkTertiary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Text((bill.isIncome ? "+" : "-") + "¥" + AmountFormatter.display(bill.amount))
                .font(LieflatFont.number(13, weight: .semibold))
                .foregroundStyle(palette.ink)
        }
    }

    private var typingCard: some View {
        HStack(spacing: 8) {
            LieflatIcon(name: .ai, size: 15, color: palette.ink, hairColor: palette.inkTertiary)
            Text("正在分析账单…")
                .font(LieflatFont.small(12))
                .foregroundStyle(palette.inkSecondary)
            Spacer()
            ProgressView()
                .controlSize(.mini)
                .tint(palette.ink)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }

    // MARK: - Composer

    private var composer: some View {
        VStack(spacing: 0) {
            if let error = voice.errorMessage {
                composerNotice(text: error, dismiss: { voice.clearError() })
            } else if let error = vm.errorMessage {
                composerNotice(text: error, dismiss: { vm.errorMessage = nil })
            }
            if !vm.messages.isEmpty && !voice.isActive {
                quickReplies
            }
            HStack(alignment: .bottom, spacing: 10) {
                inputField
                Button {
                    sendInput()
                } label: {
                    Group {
                        if vm.isSending {
                            ProgressView()
                                .controlSize(.small)
                                .tint(palette.onInverse)
                        } else {
                            LieflatIcon(name: .send,
                                        size: 17,
                                        color: canSend ? palette.onInverse : palette.inkFaint,
                                        hairColor: palette.onInverse.opacity(0.7),
                                        slotColor: canSend ? palette.inverseFill : palette.chipFill)
                        }
                    }
                    .frame(width: 42, height: 42)
                    .background(
                        Circle().fill(canSend ? palette.inverseFill : palette.chipFill)
                    )
                }
                .buttonStyle(.plain)
                .disabled(!canSend || voice.isActive)
                .accessibilityLabel("发送")
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, keyboardVisible ? 8 : 86)
            .background(palette.bg)
        }
        .overlay(alignment: .top) {
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
    }

    private var inputField: some View {
        Group {
            if isEditingInput {
                HStack(alignment: .center, spacing: 8) {
                    TextField("例如：午饭 35，打车 26（长按语音）", text: $vm.input, axis: .vertical)
                        .font(LieflatFont.body(14))
                        .foregroundStyle(palette.ink)
                        .lineLimit(1...4)
                        .focused($inputFocused)
                        .submitLabel(.send)
                        .onSubmit {
                            sendInput()
                        }
                    Button {
                        beginVoiceInput()
                    } label: {
                        LieflatIcon(name: .mic, size: 15, color: palette.inkTertiary, hairColor: palette.inkFaint)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("语音输入")
                }
            } else {
                HStack(alignment: .center, spacing: 8) {
                    Text(vm.input.isEmpty ? "例如：午饭 35，打车 26（长按语音）" : vm.input)
                        .font(LieflatFont.body(14))
                        .foregroundStyle(vm.input.isEmpty ? palette.inkFaint : palette.ink)
                        .lineLimit(4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    LieflatIcon(name: .mic, size: 15, color: palette.inkTertiary, hairColor: palette.inkFaint)
                        .accessibilityHidden(true)
                }
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous).fill(palette.chipFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(isEditingInput ? palette.hairlineStrong : Color.clear, lineWidth: 1)
        )
        .overlay {
            if !isEditingInput {
                AIInputPressOverlay(
                    onTap: {
                        isEditingInput = true
                    },
                    onLongPressStart: beginVoiceInput,
                    onLongPressEnd: { voice.end() },
                    onLongPressCancel: { voice.cancel() }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .accessibilityLabel("输入框，轻点输入，长按说话")
    }

    private func composerNotice(text: String, dismiss: @escaping () -> Void) -> some View {
        HStack(alignment: .top, spacing: 8) {
            LieflatIcon(name: .warning, size: 12, color: palette.inkSecondary, hairColor: palette.inkTertiary)
            Text(text)
                .font(LieflatFont.small(11))
                .foregroundStyle(palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button(action: dismiss) {
                Text("知道了")
                    .font(LieflatFont.tick(10))
                    .foregroundStyle(palette.inkSecondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .background(palette.card)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
    }

    private var quickReplies: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(AIAccountViewModel.promptCards) { card in
                    Button {
                        inputFocused = false
                        vm.send(card.prompt)
                    } label: {
                        Text(card.title)
                            .font(LieflatFont.small(11))
                            .foregroundStyle(vm.isSending ? palette.inkFaint : palette.inkSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                Capsule(style: .continuous).fill(palette.card)
                            )
                            .overlay(
                                Capsule(style: .continuous).strokeBorder(palette.hairline, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(vm.isSending)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
    }
}

private enum AIAgentStyle {
    static var cardCount: Int { AIAccountViewModel.promptCards.count }
}

// MARK: - 可靠的长按手势覆盖层（UIKit）

private struct AIInputPressOverlay: UIViewRepresentable {
    let onTap: () -> Void
    let onLongPressStart: () -> Void
    let onLongPressEnd: () -> Void
    let onLongPressCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onTap: onTap,
                    onLongPressStart: onLongPressStart,
                    onLongPressEnd: onLongPressEnd,
                    onLongPressCancel: onLongPressCancel)
    }

    func makeUIView(context: Context) -> PressView {
        let view = PressView()
        view.backgroundColor = .clear
        view.isOpaque = false

        let longPress = UILongPressGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleLongPress(_:))
        )
        longPress.minimumPressDuration = 0.28
        longPress.allowableMovement = 70
        longPress.cancelsTouchesInView = true
        longPress.delegate = context.coordinator
        view.addGestureRecognizer(longPress)

        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        tap.delegate = context.coordinator
        view.addGestureRecognizer(tap)

        context.coordinator.longPress = longPress
        context.coordinator.tap = tap
        return view
    }

    func updateUIView(_ uiView: PressView, context: Context) {
        context.coordinator.onTap = onTap
        context.coordinator.onLongPressStart = onLongPressStart
        context.coordinator.onLongPressEnd = onLongPressEnd
        context.coordinator.onLongPressCancel = onLongPressCancel
    }

    final class PressView: UIView {
        override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            bounds.contains(point)
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onTap: () -> Void
        var onLongPressStart: () -> Void
        var onLongPressEnd: () -> Void
        var onLongPressCancel: () -> Void
        weak var longPress: UILongPressGestureRecognizer?
        weak var tap: UITapGestureRecognizer?

        init(onTap: @escaping () -> Void,
             onLongPressStart: @escaping () -> Void,
             onLongPressEnd: @escaping () -> Void,
             onLongPressCancel: @escaping () -> Void) {
            self.onTap = onTap
            self.onLongPressStart = onLongPressStart
            self.onLongPressEnd = onLongPressEnd
            self.onLongPressCancel = onLongPressCancel
        }

        @objc func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
            switch gesture.state {
            case .began:
                // 避免松手时再触发一次 tap
                tap?.isEnabled = false
                tap?.isEnabled = true
                onLongPressStart()
            case .ended:
                onLongPressEnd()
            case .cancelled, .failed:
                onLongPressCancel()
            default:
                break
            }
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            onTap()
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            false
        }
    }
}

// MARK: - 语音输入浮层

private struct AIVoiceInputOverlay: View {
    @ObservedObject var voice: AIVoiceInputController
    let palette: LieflatPalette

    private var title: String {
        switch voice.phase {
        case .idle: return ""
        case .preparing: return "正在准备语音输入"
        case .recording: return "正在聆听"
        case .transcribing: return "正在识别语音"
        }
    }

    private var subtitle: String {
        switch voice.phase {
        case .idle: return ""
        case .preparing: return "首次使用需允许麦克风与语音识别权限"
        case .recording: return "松开手指，识别成文字后自动发送"
        case .transcribing: return "正在把语音转成文字…"
        }
    }

    var body: some View {
        ZStack {
            palette.ink.opacity(0.24)
                .ignoresSafeArea()
            VStack {
                Spacer()
                card
                    .padding(.horizontal, 28)
                Spacer()
            }
        }
        .allowsHitTesting(voice.phase == .transcribing)
    }

    private var card: some View {
        VStack(spacing: 14) {
            Text("VOICE INPUT · 语音输入")
                .font(LieflatFont.eyebrow(10))
                .tracking(1.5)
                .foregroundStyle(palette.inkTertiary)

            ZStack {
                Circle()
                    .strokeBorder(palette.hairline, lineWidth: 1)
                    .frame(width: 104, height: 104)
                Circle()
                    .fill(palette.chipFill)
                    .frame(width: 82, height: 82)
                LieflatIcon(name: .mic, size: 30, color: palette.ink, hairColor: palette.inkSecondary)
                if voice.phase == .recording {
                    Circle()
                        .strokeBorder(palette.ink.opacity(0.16), lineWidth: 1)
                        .frame(width: 104 + CGFloat(voice.level) * 28,
                               height: 104 + CGFloat(voice.level) * 28)
                }
            }
            .frame(height: 112)

            VStack(spacing: 4) {
                Text(title)
                    .font(LieflatFont.headline(17))
                    .foregroundStyle(palette.ink)
                Text(subtitle)
                    .font(LieflatFont.small(11))
                    .foregroundStyle(palette.inkTertiary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if voice.phase == .recording {
                waveform
            } else {
                ProgressView()
                    .controlSize(.small)
                    .tint(palette.ink)
                    .frame(height: 30)
            }

            Divider().overlay(palette.hairline)

            HStack(spacing: 8) {
                Text("按住说话")
                Text("·").foregroundStyle(palette.inkFaint)
                Text("松开自动发送")
                Text("·").foregroundStyle(palette.inkFaint)
                Text("上移取消")
            }
            .font(LieflatFont.micro(10))
            .foregroundStyle(palette.inkTertiary)

            if voice.phase == .transcribing {
                Button {
                    voice.cancel()
                } label: {
                    Text("取消本次语音输入")
                        .font(LieflatFont.small(11))
                        .foregroundStyle(palette.inkSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule(style: .continuous).fill(palette.bg))
                        .overlay(
                            Capsule(style: .continuous).strokeBorder(palette.hairline, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(palette.hairlineStrong, lineWidth: 1)
        )
    }

    private var waveform: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<18, id: \.self) { index in
                Capsule()
                    .fill(palette.ink)
                    .frame(width: 3, height: voiceBarHeight(index))
            }
        }
        .frame(height: 30)
    }

    private func voiceBarHeight(_ index: Int) -> CGFloat {
        let level = CGFloat(max(0, min(1, voice.level)))
        let wave = abs(sin(Double(index) * 0.72 + 0.35))
        return 4 + CGFloat(wave) * (7 + level * 19)
    }
}

// MARK: - 结构化分析报告

private struct AIAnalysisReportView: View {
    let report: AIAnalysisReport
    let palette: LieflatPalette

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if headerVisible {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if let title = report.title, !title.isEmpty {
                        Text(title)
                            .font(LieflatFont.headline(14))
                            .foregroundStyle(palette.ink)
                    }
                    Spacer(minLength: 6)
                    if let period = report.period, !period.isEmpty {
                        Text(period)
                            .font(LieflatFont.tick(9))
                            .foregroundStyle(palette.inkFaint)
                    }
                }
            }
            if !report.metrics.isEmpty {
                AIReportMetricsView(metrics: report.metrics, palette: palette)
            }
            ForEach(Array(report.sections.enumerated()), id: \.offset) { _, section in
                AIReportSectionView(section: section, palette: palette)
            }
            if !report.highlights.isEmpty {
                AIReportHighlightsView(highlights: report.highlights, palette: palette)
            }
        }
    }

    private var headerVisible: Bool {
        !(report.title ?? "").isEmpty || !(report.period ?? "").isEmpty
    }
}

private struct AIReportMetricsView: View {
    let metrics: [AIReportMetric]
    let palette: LieflatPalette

    var body: some View {
        Group {
            if metrics.count == 3 {
                VStack(alignment: .leading, spacing: 12) {
                    metricCell(metrics[0], valueSize: 22)
                    Rectangle()
                        .fill(palette.hairline)
                        .frame(height: 1)
                    HStack(alignment: .top, spacing: 12) {
                        metricCell(metrics[1], valueSize: 15)
                        metricCell(metrics[2], valueSize: 15)
                    }
                }
            } else {
                LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                    ForEach(Array(metrics.enumerated()), id: \.offset) { _, metric in
                        metricCell(metric, valueSize: metrics.count == 1 ? 22 : 17)
                    }
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(palette.bg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }

    private var columns: [GridItem] {
        let count = metrics.count == 1 ? 1 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: count)
    }

    private func metricCell(_ metric: AIReportMetric, valueSize: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(metric.label)
                .font(LieflatFont.micro(10))
                .foregroundStyle(palette.inkTertiary)
                .lineLimit(1)
            Text(metric.value)
                .font(LieflatFont.number(valueSize, weight: .semibold))
                .foregroundStyle(palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            if let delta = metric.delta, !delta.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    if let arrow = directionArrow(metric.direction) {
                        Text(arrow)
                            .font(LieflatFont.number(10, weight: .semibold))
                            .foregroundStyle(palette.inkSecondary)
                    }
                    Text(delta)
                        .font(LieflatFont.micro(10))
                        .foregroundStyle(palette.inkTertiary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func directionArrow(_ direction: String?) -> String? {
        let value = (direction ?? "").lowercased()
        if value.isEmpty { return nil }
        if value.contains("up") || value.contains("good") || value.contains("positive") || value.contains("rise") {
            return "↑"
        }
        if value.contains("down") || value.contains("bad") || value.contains("negative") || value.contains("fall") {
            return "↓"
        }
        if value.contains("flat") || value.contains("neutral") || value.contains("same") {
            return "→"
        }
        return nil
    }
}

private struct AIReportSectionView: View {
    let section: AIReportSection
    let palette: LieflatPalette

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !section.heading.isEmpty {
                Text(section.heading)
                    .font(LieflatFont.eyebrow(10))
                    .tracking(1.0)
                    .foregroundStyle(palette.inkTertiary)
            }
            VStack(spacing: 0) {
                ForEach(Array(section.items.enumerated()), id: \.offset) { index, item in
                    AIReportItemRow(item: item, palette: palette)
                    if index < section.items.count - 1 {
                        Rectangle()
                            .fill(palette.hairline)
                            .frame(height: 1)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(palette.bg)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 1)
            )
        }
    }
}

private struct AIReportItemRow: View {
    let item: AIReportItem
    let palette: LieflatPalette

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.label)
                        .font(LieflatFont.small(13))
                        .foregroundStyle(palette.ink)
                    if let detail = item.detail, !detail.isEmpty {
                        Text(detail)
                            .font(LieflatFont.micro(10))
                            .foregroundStyle(palette.inkTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 8)
                Text(item.value)
                    .font(LieflatFont.number(13, weight: .semibold))
                    .foregroundStyle(palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            if let ratio = item.ratio {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(palette.chipFill)
                        Capsule()
                            .fill(palette.data)
                            .frame(width: max(ratio > 0 ? 3 : 0, geo.size.width * CGFloat(min(max(ratio, 0), 1))))
                    }
                }
                .frame(height: 5)
            }
        }
        .padding(.vertical, 9)
    }
}

private struct AIReportHighlightsView: View {
    let highlights: [String]
    let palette: LieflatPalette

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("要点")
                .font(LieflatFont.eyebrow(10))
                .tracking(1.0)
                .foregroundStyle(palette.inkTertiary)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(highlights.enumerated()), id: \.offset) { _, highlight in
                    HStack(alignment: .top, spacing: 8) {
                        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                            .fill(palette.data)
                            .frame(width: 4, height: 4)
                            .padding(.top, 6)
                        Text(highlight)
                            .font(LieflatFont.small(12))
                            .foregroundStyle(palette.inkSecondary)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(palette.bg)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 1)
            )
        }
    }
}

#Preview {
    AIAccountView()
        .environmentObject(TabBarVisibility())
}
