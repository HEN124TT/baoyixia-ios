//
//  Match.swift
//  抱一下 · iOS
//
//  真实配对：与安卓 1.0.26 同一套语义
//  ① 进队 /api/join ② 每秒轮询 /api/poll
//  ③ 约 8.4 秒（7 次轮询）还没人，静默退队，改用本地陪抱伙伴
//  ④ 抱着的时候 /api/tap 互相拍背、/api/words 各递一句话
//  ⑤ 松开时 /api/leave，下次点「抱一下」重新排真人
//

import Foundation
import SwiftUI

@MainActor
final class MatchEngine: ObservableObject {

    enum Phase: Equatable {
        case idle
        case waiting
        case matched      // 真人
        case bot          // 本地陪抱伙伴
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var partnerSkinID: String?
    @Published private(set) var partnerPetID: String?

    /// 对方递来的话；每来一句 seq + 1，界面靠它弹一次气泡
    @Published private(set) var partnerSaid: String = ""
    @Published private(set) var partnerSaidSeq: Int = 0
    /// 对方拍了我几下
    @Published private(set) var partnerPats: Int = 0

    private var ticket: String?
    private var waitTask: Task<Void, Never>?
    private var beatTask: Task<Void, Never>?

    var isActive: Bool { phase != .idle }

    /// 这一局的配对号，猜题 / 协作 / 递话都要用它
    var currentTicket: String? { ticket }

    /// 本地伙伴回的那一句（只在 bot 局用，一次一句，不刷屏）
    private let botReplies = [
        "（他：我也是。）",
        "（他：抱着就好。）",
        "（他笑了一下，没说话。）",
        "（他把下巴放在你肩上。）",
        "（他：今天有点累。）",
        "（他轻轻拍了拍你。）"
    ]

    // MARK: - 进队

    func begin(token: String,
               skin: String,
               pet: String,
               localPartner: @escaping () -> (String, String),
               matched: @escaping (Bool) -> Void) {
        cancel()
        phase = .waiting

        waitTask = Task { [weak self] in
            guard let self else { return }

            var joined: [String: Any]?
            do {
                joined = try await API.shared.matchJoin(token: token, skin: skin, pet: pet)
            } catch {
                joined = nil
            }

            guard let joined, let t = joined["ticket"] as? String else {
                // 网络不通：不把人卡在排队页，直接进本地陪抱
                self.fallbackToBot(localPartner: localPartner, matched: matched)
                return
            }

            self.ticket = t

            // 服务端若直接给了配对（试玩模式），立刻进
            if (joined["status"] as? String) == "matched",
               let p = joined["partner"] as? [String: Any] {
                self.apply(partner: p)
                self.phase = .matched
                self.startHeartbeat()
                matched(true)
                return
            }

            var polls = 0
            while !Task.isCancelled {
                polls += 1
                if polls > 7 {                       // 7 × 1.2s ≈ 8.4s
                    await API.shared.matchLeave(ticket: t)
                    self.ticket = nil
                    self.fallbackToBot(localPartner: localPartner, matched: matched)
                    return
                }
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                if Task.isCancelled { return }
                if let r = try? await API.shared.matchPoll(ticket: t) {
                    if (r["status"] as? String) == "matched",
                       let p = r["partner"] as? [String: Any] {
                        self.apply(partner: p)
                        self.phase = .matched
                        self.startHeartbeat()
                        matched(true)
                        return
                    }
                }
            }
        }
    }

    private func fallbackToBot(localPartner: () -> (String, String),
                               matched: (Bool) -> Void) {
        let p = localPartner()
        partnerSkinID = p.0
        partnerPetID = p.1
        phase = .bot
        matched(false)
    }

    private func apply(partner p: [String: Any]) {
        if let s = p["skin"] as? String { partnerSkinID = s }
        if let pe = p["pet"] as? String { partnerPetID = pe }
    }

    // MARK: - 真人局：轮询拍背与递话

    private func startHeartbeat() {
        beatTask?.cancel()
        beatTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                guard let t = self.ticket else { return }
                try? await Task.sleep(nanoseconds: 1_800_000_000)
                if Task.isCancelled { return }
                if let n = try? await API.shared.matchTaps(ticket: t), n > self.partnerPats {
                    self.partnerPats = n
                }
                if let w = try? await API.shared.matchWords(ticket: t),
                   !w.isEmpty, w != self.partnerSaid {
                    self.partnerSaid = w
                    self.partnerSaidSeq += 1
                }
            }
        }
    }

    // MARK: - 互动

    func pat() {
        if phase == .matched, let t = ticket {
            Task { try? await API.shared.matchTap(ticket: t) }
            return
        }
        if phase == .bot, Bool.random(probability: 0.5) {
            partnerPats += 1
        }
    }

    func say(_ text: String) {
        if phase == .matched, let t = ticket {
            Task { [weak self] in
                guard let self else { return }
                if let other = try? await API.shared.matchSay(ticket: t, text: text),
                   !other.isEmpty {
                    self.partnerSaid = other
                    self.partnerSaidSeq += 1
                }
            }
            return
        }
        if phase == .bot {
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                guard let self, self.phase == .bot else { return }
                self.partnerSaid = self.botReplies.randomElement() ?? "（他笑了一下。）"
                self.partnerSaidSeq += 1
            }
        }
    }

    // MARK: - 收尾

    func leave() {
        if let t = ticket {
            Task { await API.shared.matchLeave(ticket: t) }
        }
        cancel()
    }

    func cancel() {
        waitTask?.cancel(); waitTask = nil
        beatTask?.cancel(); beatTask = nil
        ticket = nil
        phase = .idle
        partnerSkinID = nil
        partnerPetID = nil
        partnerSaid = ""
        partnerSaidSeq = 0
        partnerPats = 0
    }
}
