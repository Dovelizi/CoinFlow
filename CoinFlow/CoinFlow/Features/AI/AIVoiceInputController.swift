//  AIVoiceInputController.swift
//  CoinFlow
//
//  AI 记账输入框的长按语音输入：按住录音，松开走本地 ASR，转成文字后交给 AI 对话发送。
//  复用现有 AudioRecorder（m4a）与 ASRRouter（LocalASRBackend，SFSpeech）。
//

import Foundation
import Combine

@MainActor
final class AIVoiceInputController: ObservableObject {

    enum Phase: Equatable {
        case idle
        case preparing
        case recording
        case transcribing
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var level: Float = 0
    @Published var errorMessage: String?

    /// 识别成功后的文本回调（由视图注入：写入输入框 / 直接发送 AI 对话）
    var onResult: ((String) -> Void)?

    private let recorder = AudioRecorder()
    private let router = ASRRouter.shared
    private var cancellables = Set<AnyCancellable>()
    private var startTask: Task<Void, Never>?
    private var stopRequested = false
    private var discardOnStart = false

    init() {
        recorder.$level
            .receive(on: RunLoop.main)
            .sink { [weak self] value in
                self?.level = value
            }
            .store(in: &cancellables)
    }

    var isActive: Bool { phase != .idle }

    /// 长按识别开始：录音 → 松手时调用 end()。
    func begin() {
        guard phase == .idle else { return }
        errorMessage = nil
        stopRequested = false
        discardOnStart = false
        phase = .preparing
        startTask?.cancel()
        startTask = Task { [weak self] in
            await self?.startRecording()
        }
    }

    private func startRecording() async {
        let micOK = await AudioRecorder.requestMicrophonePermission()
        guard !Task.isCancelled else { return }
        guard micOK else {
            fail("麦克风权限被拒绝，请在 设置 → CoinFlow 中开启")
            return
        }
        let speechStatus = await LocalASRBackend.requestAuthorization()
        guard !Task.isCancelled else { return }
        guard speechStatus == .authorized else {
            fail("语音识别权限被拒绝，请在 设置 → CoinFlow 中开启")
            return
        }
        if discardOnStart || stopRequested {
            phase = .idle
            discardOnStart = false
            stopRequested = false
            return
        }
        do {
            try recorder.start()
            phase = .recording
        } catch {
            fail(error.localizedDescription)
            return
        }
        if discardOnStart {
            discardOnStart = false
            recorder.cancel()
            phase = .idle
            return
        }
    }

    /// 松手：如果在授权/启动阶段则标记停止；录音中则立即停止并转写。
    func end() {
        switch phase {
        case .idle:
            break
        case .preparing:
            stopRequested = true
        case .recording:
            Task { [weak self] in
                await self?.finishRecording()
            }
        case .transcribing:
            break
        }
    }

    /// 用户取消（点取消或手势中断）：丢弃本次录音。
    func cancel() {
        startTask?.cancel()
        startTask = nil
        stopRequested = false
        if phase == .preparing {
            discardOnStart = true
            phase = .idle
            return
        }
        if phase == .transcribing {
            // 取消正在进行的转写：phase 先回到 idle，finishRecording 完成后会丢弃结果
            phase = .idle
            recorder.cleanup()
            level = 0
            return
        }
        if recorder.isRecording {
            recorder.cancel()
        }
        recorder.cleanup()
        level = 0
        phase = .idle
    }

    func clearError() {
        errorMessage = nil
    }

    #if DEBUG
    /// DEBUG 预览：仅用于截图验证语音面板样式
    func debugPreview(phase: Phase, level: Float = 0.45) {
        self.phase = phase
        self.level = level
    }
    #endif

    private func finishRecording() async {
        guard phase == .recording else { return }
        let url: URL
        let duration: TimeInterval
        do {
            let result = try recorder.stop()
            url = result.url
            duration = result.duration
        } catch {
            fail(error.localizedDescription)
            return
        }
        guard duration >= 0.35 else {
            recorder.cleanup()
            level = 0
            fail("说话时间太短，请长按输入框说话")
            return
        }
        phase = .transcribing
        do {
            let routed = try await router.transcribe(audioURL: url)
            guard phase == .transcribing else {
                recorder.cleanup()
                level = 0
                return
            }
            recorder.cleanup()
            level = 0
            let text = routed.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else {
                fail("没有识别到语音内容，请再试一次")
                return
            }
            phase = .idle
            onResult?(text)
        } catch {
            guard phase == .transcribing else {
                recorder.cleanup()
                level = 0
                return
            }
            recorder.cleanup()
            fail((error as? LocalizedError)?.errorDescription ?? error.localizedDescription)
        }
    }

    private func fail(_ message: String) {
        recorder.cancel()
        recorder.cleanup()
        level = 0
        errorMessage = message
        phase = .idle
    }
}
