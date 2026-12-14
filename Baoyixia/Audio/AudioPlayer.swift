//
//  AudioPlayer.swift
//  抱一下 · iOS
//
//  BGM：16 首本地合成曲（audio/synth1..16.wav），随机不重复、播完自动下一首、一轮放完重洗。
//  遵守 iOS 音频规范：不抢其他 App 的音乐、被打断能恢复、静音开关下不出声。
//

import AVFoundation

final class AudioPlayer {
    static let shared = AudioPlayer()

    private var player: AVAudioPlayer?
    private var order: [Int] = []
    private var ptr = 0
    private var current: Int = 0
    private var mode: Mode = .silent
    /// 截图机（模拟器，没有音频设备）时整段静音，避免 AVAudioPlayer 卡住首帧
    private var muted = false

    private enum Mode { case silent, menu, scene }

    static let musicCount = 16

    private init() {
        configureSession()
        NotificationCenter.default.addObserver(self, selector: #selector(handleInterrupt(_:)),
                                              name: AVAudioSession.interruptionNotification,
                                              object: nil)
    }

    // MARK: - 会话

    private func configureSession() {
        let s = AVAudioSession.sharedInstance()
        // ambient：跟随静音开关、不打断用户正在听的音乐
        try? s.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? s.setActive(true)
    }

    // MARK: - 播放

    /// 只有真正玩起来的那几屏（等待 / 猜 / 一起做件小事 / 写半句 / 拥抱）才放曲子。
    /// 首页、注册登录、协议、选人物、选宠物、我的、宠物家、签到、小店一律安静。
    func syncInteractive(_ on: Bool) {
        guard !muted else { return }
        if on {
            // 同一段旅程里连着换屏时不切歌，一首曲子跟到底
            guard mode != .scene || player == nil else { return }
            mode = .scene
            playNextSceneBGM(forceRestart: false)
        } else {
            stop()
        }
    }

    /// 仅 DEBUG：截图 workflow 用 `-byxNoAudio` 启动时调用，整段不碰 AVAudioPlayer
    func muteForScreenshots() {
        muted = true
        player?.stop()
        player = nil
        mode = .silent
    }

    func stop() {
        player?.stop()
        player = nil
        mode = .silent
    }

    func duck(_ on: Bool) {
        player?.setVolume(on ? 1.0 : 0.0, fadeDuration: 0.35)
    }

    private func nextNumber() -> Int {
        if ptr >= order.count {
            order = Array(1...Self.musicCount).shuffled()
            // 避免和上一首撞
            if order.first == current, order.count > 1 { order.swapAt(0, 1) }
            ptr = 0
        }
        let n = order[ptr]
        ptr += 1
        return n
    }

    private func playNextSceneBGM(forceRestart: Bool) {
        guard let url = Bundle.main.url(forResource: "synth\(nextNumber())",
                                        withExtension: "wav") else { return }
        do {
            let p = try AVAudioPlayer(contentsOf: url)
            p.numberOfLoops = 0
            p.volume = 1.0
            p.delegate = CompletionRelay.shared
            CompletionRelay.shared.onFinish = { [weak self] in
                guard let self, self.mode != .silent else { return }
                self.playNextSceneBGM(forceRestart: false)
            }
            p.prepareToPlay()
            // 永远先停掉上一首，避免两首叠在一起
            player?.stop()
            p.play()
            player = p
        } catch {
            // 没有音频文件也不能影响主流程
        }
    }

    // MARK: - 被打断

    @objc private func handleInterrupt(_ note: Notification) {
        guard let info = note.userInfo,
              let raw = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
        switch type {
        case .began:
            player?.pause()
        case .ended:
            try? AVAudioSession.sharedInstance().setActive(true)
            player?.play()
        @unknown default:
            break
        }
    }
}

/// AVAudioPlayerDelegate 需要一个 NSObject，这里做个转发器
final class CompletionRelay: NSObject, AVAudioPlayerDelegate {
    static let shared = CompletionRelay()
    var onFinish: (() -> Void)?

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        onFinish?()
    }
}
