//
//  HugScreen.swift
//  抱一下 · iOS
//
//  拥抱页：一整屏画，顶上只有一句旁白，下面只有两个动作——
//  中间「递一句话」，右下「松开」。点画面会拍一下对方，摇手机会一起晃。
//

import SwiftUI
import CoreMotion
import QuartzCore

struct HugScreen: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var caption: String = ""
    @State private var showSay = false
    @State private var shownWord: String?
    @State private var showWord = false
    @State private var leaving = false
    @State private var captionSeed = 0
    @State private var showRPS = false
    @State private var rpsWins = 0
    @State private var showSafety = false

    private var spec: SceneSpec { SceneTable.spec(app.currentScene) }

    private let patLines = [
        "（他拍了拍你的背。）", "（拍到第三下，他叹了口气。）", "（你拍了拍他，他没说话。）",
        "（他把手放得更实了一点。）", "（你们谁也没动，只是拍了拍。）", "（他轻轻晃了一下。）",
        "（你晃了晃，抱得更实了。）", "（他把下巴放在你肩上。）"
    ]

    var body: some View {
        ZStack {
            HugCanvas(scene: app.currentScene,
                      me: app.mySkin.image,
                      partner: app.partnerSkin.image,
                      meSit: app.mySkin.sitImage,
                      partnerSit: app.partnerSkin.sitImage,
                      mePet: app.myPet == Pet.none ? nil : app.myPet.image,
                      partnerPet: app.partnerPet == Pet.none ? nil : app.partnerPet.image)
                .ignoresSafeArea()

            // 点一下画面 = 拍一下
            Color.clear
                .contentShape(Rectangle())
                .ignoresSafeArea()
                .onTapGesture { pat() }

            VStack(spacing: 6) {
                captionBubble
                    .padding(.top, 8)
                // 对方递来的话一旦出现在旁白里，就给一个就地举报 / 立即移除的入口
                if !app.match.partnerSaid.isEmpty, caption == app.match.partnerSaid {
                    Button {
                        Haptics.tap()
                        showSafety = true
                    } label: {
                        Label("举报 / 移除这条", systemImage: "flag")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color(red: 0.541, green: 0.294, blue: 0.180))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.90))
                                    .overlay(Capsule().strokeBorder(Color(red: 0.878, green: 0.659, blue: 0.478), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)

            // 递出去的那一句
            if showWord, let w = shownWord {
                VStack {
                    Spacer()
                    Text("你：\(w)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color(red: 0.35, green: 0.22, blue: 0.15))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .fill(Color(red: 1.0, green: 0.949, blue: 0.898))
                                .overlay(Capsule().strokeBorder(Color(red: 0.878, green: 0.659, blue: 0.478), lineWidth: 1))
                        )
                        .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
                        .padding(.horizontal, 24)
                    Spacer().frame(height: 190)
                }
                .transition(.opacity)
                .allowsHitTesting(false)
            }

            // 底部两个动作
            VStack {
                Spacer()
                HStack(alignment: .bottom) {
                    Button {
                        showRPS = true
                        Haptics.tap()
                    } label: {
                        Text(rpsWins > 0 ? "猜拳 · 赢\(rpsWins)" : "猜拳")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(Color(red: 0.541, green: 0.294, blue: 0.180))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(
                                Capsule()
                                    .fill(Color(red: 1.0, green: 0.949, blue: 0.898))
                                    .overlay(Capsule().strokeBorder(Color(red: 0.878, green: 0.659, blue: 0.478), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("猜拳")

                    Spacer()

                    Button {
                        showSay = true
                        Haptics.tap()
                    } label: {
                        Text("递一句话")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(Color(red: 0.541, green: 0.294, blue: 0.180))
                            .padding(.horizontal, 22)
                            .padding(.vertical, 11)
                            .background(
                                Capsule()
                                    .fill(Color(red: 1.0, green: 0.933, blue: 0.855))
                                    .overlay(Capsule().strokeBorder(Color(red: 0.878, green: 0.659, blue: 0.478), lineWidth: 1))
                            )
                            .shadow(color: .black.opacity(0.10), radius: 6, y: 2)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("递一句话")

                    Spacer()

                    Button {
                        leave()
                    } label: {
                        Text("松开")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(Color(red: 0.35, green: 0.32, blue: 0.30))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(Color(red: 0.98, green: 0.97, blue: 0.95).opacity(0.92))
                                    .overlay(Capsule().strokeBorder(Color.black.opacity(0.10), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("松开")
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 26)
            }
        }
        .onAppear { enter() }
        .onDisappear { stopShake() }
        .edgeBack { leave() }
        .overlay(alignment: .topLeading) {
            Button {
                leave()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("返回首页")
            .padding(.leading, 8)
            .padding(.top, 4)
        }
        .overlay(alignment: .topTrailing) {
            Button {
                Haptics.tap()
                showSafety = true
            } label: {
                Label("安全", systemImage: "shield.lefthalf.filled")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.541, green: 0.294, blue: 0.180))
                    .padding(.horizontal, 11)
                    .frame(height: 32)
                    .background(
                        Capsule()
                            .fill(Color.white.opacity(0.88))
                            .overlay(Capsule().strokeBorder(Color(red: 0.878, green: 0.659, blue: 0.478).opacity(0.5), lineWidth: 1))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("安全中心：举报或拉黑")
            .padding(.trailing, 12)
            .padding(.top, 6)
        }
        .sheet(isPresented: $showSafety) {
            SafetySheet(ticket: app.match.currentTicket ?? "") { msg in
                leaving = true
                stopShake()
                app.abortSession()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { Task { @MainActor in Notice.show(msg) } }
            }
            .environmentObject(app)
        }
        .sheet(isPresented: $showSay) {
            SaySheet { text in
                app.myWord = text
                flashWord(text)
                app.match.say(text)
            }
            .presentationDetents([.height(260)])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showRPS) {
            RPSView {
                showRPS = false
            } onPlay: { choice in
                if choice.result == 1 { rpsWins += 1 }
                Haptics.tap()
                caption = choice.caption
                captionSeed += 1
            }
            .presentationDetents([.height(300)])
        }
        .onChange(of: app.match.partnerSaidSeq) { _, _ in
            let said = app.match.partnerSaid
            guard !said.isEmpty else { return }
            caption = said
            captionSeed += 1
            Haptics.tap()
        }
        .onChange(of: app.match.partnerPats) { _, _ in
            caption = "（他拍了拍你的背。）"
            captionSeed += 1
        }
    }

    // MARK: - 顶部旁白

    private var captionBubble: some View {
        Text(caption.isEmpty ? spec.caption : caption)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(Color(red: 0.28, green: 0.24, blue: 0.21))
            .lineLimit(2)
            .minimumScaleFactor(0.85)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(
                Capsule()
                    .fill(Color(red: 1.0, green: 0.984, blue: 0.965).opacity(0.94))
                    .overlay(Capsule().strokeBorder(Color.black.opacity(0.10), lineWidth: 1))
            )
            .shadow(color: .black.opacity(0.10), radius: 8, y: 2)
            .id(captionSeed)
            .transition(.opacity)
            .accessibilityLabel(caption.isEmpty ? spec.caption : caption)
    }

    // MARK: - 行为

    private func enter() {
        if app.currentScene == 0 { app.rerollSceneOnly() }
        caption = spec.caption
        captionSeed += 1
        startShake()
    }

    private func pat() {
        guard !leaving else { return }
        Haptics.tap()
        caption = patLines.randomElement() ?? spec.caption
        captionSeed += 1
        app.match.pat()
    }

    private func shake() {
        guard !leaving else { return }
        Haptics.heavy()
        caption = ["（两个人一起晃了一下。）", "（他笑了一下，没出声。）", "（差点站不稳，抱得更紧了。）"].randomElement()!
        captionSeed += 1
    }

    private func flashWord(_ text: String) {
        shownWord = text
        withAnimation(.easeOut(duration: 0.25)) { showWord = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
            withAnimation(.easeInOut(duration: 0.6)) { showWord = false }
        }
    }

    private func leave() {
        guard !leaving else { return }
        leaving = true
        Haptics.success()
        app.endHug()
    }

    // MARK: - 摇一摇

    private static let motion = CMMotionManager()
    private static var detector: ShakeDetector?

    private func startShake() {
        guard !reduceMotion, Self.motion.isAccelerometerAvailable else { return }
        let d = ShakeDetector { [self] in shake() }
        Self.detector = d
        Self.motion.accelerometerUpdateInterval = 0.05
        Self.motion.startAccelerometerUpdates(to: OperationQueue.main) { data, _ in
            guard let data else { return }
            d.feed(acceleration: data.acceleration)
        }
    }

    private func stopShake() {
        Self.motion.stopAccelerometerUpdates()
        Self.detector = nil
    }
}

// MARK: - 摇一摇判定（加速度突变 > 3.4，800ms 冷却）

final class ShakeDetector {
    private let onShake: () -> Void
    private var last: CFTimeInterval = 0
    private var prev: (Double, Double, Double) = (0, 0, 0)
    private var primed = false

    init(onShake: @escaping () -> Void) { self.onShake = onShake }

    func feed(acceleration a: CMAcceleration) {
        defer { prev = (a.x, a.y, a.z) }
        guard primed else { primed = true; return }

        let dx = a.x - prev.0, dy = a.y - prev.1, dz = a.z - prev.2
        let jump = sqrt(dx * dx + dy * dy + dz * dz)
        guard jump > 0.28 else { return }          // 0.28 约等于 3.4 m/s² 的突变

        let now = CACurrentMediaTime()
        guard now - last > 0.8 else { return }
        last = now
        onShake()
    }
}

// MARK: - 递一句话

struct SaySheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var error: String?
    @FocusState private var focused: Bool

    let onSend: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("递一句话")
                .font(.headline)

            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("写一句就好，20 字以内")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                        .padding(.top, 8)
                        .padding(.leading, 5)
                        .allowsHitTesting(false)
                }
                TextField("", text: $text, axis: .vertical)
                    .font(.subheadline)
                    .lineLimit(2...3)
                    .focused($focused)
                    .onChange(of: text) { _, new in
                        if new.count > SayGuard.maxLength {
                            text = String(new.prefix(SayGuard.maxLength))
                        }
                        error = nil
                    }
                    .padding(8)
            }
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.card)
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Theme.hairline, lineWidth: 1))
            )

            HStack {
                Text("\(text.count)/\(SayGuard.maxLength)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Spacer()
                if let error {
                    Text(error)
                        .font(.caption2)
                        .foregroundStyle(.red)
                }
            }

            Button {
                if let reason = SayGuard.check(text) {
                    error = reason
                    Haptics.heavy()
                    return
                }
                onSend(text.trimmingCharacters(in: .whitespacesAndNewlines))
                Haptics.success()
                dismiss()
            } label: {
                Text("递给他")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 14))
            .tint(Theme.accent)
            .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            Spacer(minLength: 0)
        }
        .padding(20)
        .onAppear { focused = true }
    }
}
