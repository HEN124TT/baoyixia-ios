//
//  CoopScreen.swift
//  抱一下 · iOS
//
//  一起做件小事：和安卓 1.0.26 同一个 CoopView 六幕（撑伞 / 划船 / 关灯 / 数到三 / 风筝 / 雪人）。
//  进页面先问一次 /api/csync 拿这一局的场景（派到第 7 幕就转「各写半句」），
//  之后自己点一下 → POST /api/tap；每 0.7 秒 GET /api/tap 同步对方拍了几下。
//  两个人的点击加起来到本场景需要的次数就「（做完了。）」，2.2 秒后进拥抱；60 秒兜底。
//

import SwiftUI
import UIKit

@MainActor
struct CoopScreen: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var scene = 1
    @State private var prog: CGFloat = 0
    @State private var progRaw: CGFloat = 0
    @State private var tilt: CGFloat = 0
    @State private var tiltTarget: CGFloat = 0
    @State private var tapsMine = 0
    @State private var tapsTheirs = 0
    @State private var regularTaps = 0
    @State private var lastInterval: TimeInterval = 0
    @State private var lastTapAt: TimeInterval = 0
    @State private var narText: String?
    @State private var narAt: TimeInterval = 0
    @State private var lastCheck = 0
    @State private var done = false
    @State private var doneAt: TimeInterval = 0
    @State private var bubbleShownAt: TimeInterval = 0
    @State private var leaving = false
    @State private var ticker: Task<Void, Never>?
    @State private var showSafety = false

    /// 每个场景两个人加起来要点多少下（与安卓 NEED 一致）
    private static let need: [Int] = [0, 14, 16, 12, 3, 14, 16]

    private static let narr: [Int: [String]] = [
        1: ["雨声小了一点。", "两个人都没说话。", "伞骨上还挂着水。"],
        2: ["桨声对上了。", "船身轻轻晃了一下。", "对岸越来越近。"],
        3: ["灯罩暗了一圈。", "两个人的影子叠在一起。", "屋里开始有暖色。"],
        4: ["一。", "二。", "三。"],
        5: ["线绷紧了。", "风筝往上抬了一截。", "风正好在手里。"],
        6: ["雪球大了一圈。", "手指冻得发红。", "雪人有点歪。"]
    ]

    private var ticket: String? { app.match.currentTicket }

    private var meImage: UIImage? { app.mySkin.image }
    private var otherImage: UIImage? { app.partnerSkin.image }

    var body: some View {
        ZStack {
            CoopCanvas(scene: scene,
                       prog: prog,
                       tilt: tilt,
                       done: done,
                       doneAt: doneAt,
                       narText: narText,
                       narAt: narAt,
                       bubbleShownAt: bubbleShownAt,
                       me: meImage,
                       other: otherImage,
                       reduceMotion: reduceMotion)
            .ignoresSafeArea()

            Color.clear
                .contentShape(Rectangle())
                .ignoresSafeArea()
                .onTapGesture { tap() }

            VStack {
                HStack {
                    Button { leave() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("返回首页")

                    Spacer()

                    Button {
                        Haptics.tap()
                        showSafety = true
                    } label: {
                        Label("安全", systemImage: "shield.lefthalf.filled")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(Color(red: 0.541, green: 0.294, blue: 0.180))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.90))
                                    .overlay(Capsule().strokeBorder(Color(red: 0.878, green: 0.659, blue: 0.478).opacity(0.5), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("安全中心：举报或拉黑")
                    .padding(.trailing, 6)

                    Button { leave() } label: {
                        Text("先走了")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(Color(red: 0.337, green: 0.290, blue: 0.259))
                            .padding(.horizontal, 15)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(Color(red: 1.0, green: 0.988, blue: 0.969).opacity(0.92))
                                    .overlay(Capsule().strokeBorder(Color(red: 0.753, green: 0.627, blue: 0.565).opacity(0.31), lineWidth: 1))
                            )
                            .shadow(color: .black.opacity(0.14), radius: 5, y: 2)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("先走了")
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                Spacer()
            }
        }
        .onAppear { bubbleShownAt = Date().timeIntervalSinceReferenceDate }
        .task { await start() }
        .onDisappear {
            ticker?.cancel()
            ticker = nil
        }
        .edgeBack { leave() }
        .sheet(isPresented: $showSafety) {
            SafetySheet(ticket: ticket ?? "") { msg in
                leaving = true
                ticker?.cancel()
                app.abortSession()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { Task { @MainActor in Notice.show(msg) } }
            }
            .environmentObject(app)
        }
    }

    // MARK: - 开局

    private func start() async {
        guard let t = ticket else {
            startTicker()
            startWatchdog()
            return
        }
        if let r = try? await API.shared.coopSync(ticket: t) {
            let s = (r["scene"] as? Int) ?? 1
            if s == 7 {                       // 这一局是「各写半句」
                app.startWords()
                return
            }
            if s >= 1 && s <= 6 { scene = s }
        }
        startTicker()
        pollTheirs()
        startWatchdog()
    }

    private func startWatchdog() {
        Task {
            try? await Task.sleep(nanoseconds: 60_000_000_000)
            if !leaving { endCoop() }
        }
    }

    /// 平滑倾斜 + 25/50/75% 旁白
    private func startTicker() {
        ticker?.cancel()
        ticker = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 120_000_000)
                if Task.isCancelled { return }
                let now = Date().timeIntervalSinceReferenceDate
                await MainActor.run {
                    if now - lastTapAt > 0.9 { tiltTarget -= tiltTarget * 0.12 }
                    tilt += (tiltTarget - tilt) * 0.35

                    let chk = Int(floor(prog * 4))
                    if !done && chk > lastCheck && chk >= 1 && chk <= 3,
                       let pool = Self.narr[scene], pool.count >= chk {
                        lastCheck = chk
                        narText = pool[chk - 1]
                        narAt = now
                    }
                }
            }
        }
    }

    // MARK: - 对方

    private func pollTheirs() {
        guard let t = ticket else { return }
        Task {
            while !Task.isCancelled && !leaving {
                try? await Task.sleep(nanoseconds: 700_000_000)
                if Task.isCancelled || leaving { return }
                if let n = try? await API.shared.matchTaps(ticket: t) {
                    await MainActor.run {
                        if n > tapsTheirs {
                            tapsTheirs = n
                            syncProg()
                        }
                    }
                }
            }
        }
    }

    // MARK: - 自己点

    private func tap() {
        guard !done, !leaving else { return }
        Haptics.tap()
        let now = Date().timeIntervalSinceReferenceDate
        recordRhythm(now)
        tapsMine += 1
        lastTapAt = now
        if let t = ticket {
            Task { try? await API.shared.matchTap(ticket: t) }
        }
        syncProg()
    }

    private func recordRhythm(_ now: TimeInterval) {
        guard scene == 6 else { return }
        if lastTapAt > 0 {
            let gap = now - lastTapAt
            var ok = gap >= 0.42 && gap <= 1.10
            if ok && lastInterval > 0 {
                ok = abs(gap - lastInterval) <= max(0.18, lastInterval * 0.45)
            }
            regularTaps = ok ? regularTaps + 1 : 0
            lastInterval = gap
        }
    }

    private func syncProg() {
        let need = Self.need[max(0, min(scene, Self.need.count - 1))]
        guard need > 0 else { return }
        var raw: CGFloat
        if scene == 6 {
            raw = min(1, CGFloat(regularTaps + tapsTheirs) / CGFloat(need))
            progRaw = raw < progRaw ? max(0, progRaw - 0.04) : raw
        } else {
            raw = min(1, max(0, CGFloat(tapsMine + tapsTheirs) / CGFloat(need)))
            progRaw = raw
        }
        tiltTarget = max(-1, min(1, CGFloat(tapsMine - tapsTheirs) / 9))
        withAnimation(.easeOut(duration: 0.18)) { prog = progRaw }

        if progRaw >= 1 && !done {
            done = true
            doneAt = Date().timeIntervalSinceReferenceDate
            Task {
                try? await Task.sleep(nanoseconds: 2_200_000_000)
                endCoop()
            }
        }
    }

    private func endCoop() {
        guard !leaving else { return }
        leaving = true
        ticker?.cancel()
        Haptics.success()
        app.startHug(realPartner: true)
    }

    private func leave() {
        guard !leaving else { return }
        leaving = true
        ticker?.cancel()
        app.endHug()
    }
}

// MARK: - 画布

private struct CoopCanvas: View {
    let scene: Int
    let prog: CGFloat
    let tilt: CGFloat
    let done: Bool
    let doneAt: TimeInterval
    let narText: String?
    let narAt: TimeInterval
    let bubbleShownAt: TimeInterval
    let me: UIImage?
    let other: UIImage?
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 1.0 / 8 : 1.0 / 60,
                                paused: reduceMotion)) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                draw(ctx: &ctx, size: size, t: t, now: t)
            }
        }
        .background(Color(red: 0.14, green: 0.16, blue: 0.24))
    }

    // MARK: 通用

    private func linear(_ colors: [Color], _ a: CGPoint, _ b: CGPoint) -> GraphicsContext.Shading {
        .linearGradient(Gradient(colors: colors), startPoint: a, endPoint: b)
    }

    private func radial(_ colors: [Color], _ c: CGPoint, _ r0: CGFloat, _ r1: CGFloat) -> GraphicsContext.Shading {
        .radialGradient(Gradient(colors: colors), center: c, startRadius: r0, endRadius: r1)
    }

    private func blend(_ a: (CGFloat, CGFloat, CGFloat), _ b: (CGFloat, CGFloat, CGFloat), _ k: CGFloat) -> Color {
        let kk = max(0, min(1, k))
        return Color(red: Double(a.0 + (b.0 - a.0) * kk),
                     green: Double(a.1 + (b.1 - a.1) * kk),
                     blue: Double(a.2 + (b.2 - a.2) * kk))
    }

    private var charAspect: CGFloat {
        guard let a = me?.size, let b = other?.size, a.height > 1, b.height > 1 else { return 0.72 }
        return ((a.width / a.height) + (b.width / b.height)) / 2
    }

    private func fitHeight(_ size: CGSize, base: CGFloat, min minH: CGFloat, availableW: CGFloat) -> CGFloat {
        guard me != nil, other != nil else { return base }
        let byWidth = availableW / max(0.12, charAspect * 2)
        return max(minH, min(base, byWidth))
    }

    private func stand(_ ctx: inout GraphicsContext, _ img: UIImage?, x: CGFloat, groundY: CGFloat, th: CGFloat) {
        guard let img else { return }
        let ww = th * img.size.width / max(1, img.size.height)
        var shadow = Path()
        shadow.addEllipse(in: CGRect(x: x - ww * 0.30, y: groundY - 4, width: ww * 0.60, height: 9))
        ctx.fill(shadow, with: .color(.black.opacity(0.12)))
        ctx.draw(Image(uiImage: img), in: CGRect(x: x - ww / 2, y: groundY - th, width: ww, height: th))
    }

    private func sitter(_ ctx: inout GraphicsContext, _ img: UIImage?, x: CGFloat, y: CGFloat,
                        th: CGFloat, lean: CGFloat, t: Double) {
        guard let img else { return }
        let bob = CGFloat(sin(t * 1.6)) * 2
        let ww = th * img.size.width / max(1, img.size.height)
        let rect = CGRect(x: x - ww / 2, y: y - th + bob, width: ww, height: th)
        ctx.drawLayer { layer in
            layer.translateBy(x: x, y: y)
            layer.rotate(by: .degrees(Double(lean * 0.25)))
            layer.translateBy(x: -x, y: -y)
            layer.draw(Image(uiImage: img), in: rect)
        }
    }

    /// 伞面 / 风筝中间那块白色圆底的 ∞
    private func logo(_ ctx: inout GraphicsContext, center: CGPoint, r: CGFloat) {
        var plate = Path()
        plate.addEllipse(in: CGRect(x: center.x - r * 0.62, y: center.y - r * 0.62,
                                    width: r * 1.24, height: r * 1.24))
        ctx.fill(plate, with: .color(Color(red: 1.0, green: 0.992, blue: 0.973).opacity(0.95)))

        let rr = r * 0.26
        for dx in [-rr * 0.9, rr * 0.9] {
            var ring = Path()
            ring.addEllipse(in: CGRect(x: center.x + dx - rr, y: center.y - rr,
                                       width: rr * 2, height: rr * 2))
            ctx.stroke(ring, with: .color(Theme.accent), lineWidth: max(1.4, r * 0.09))
        }
    }

    // MARK: 主绘制

    private func draw(ctx: inout GraphicsContext, size: CGSize, t: Double, now: TimeInterval) {
        let w = size.width, h = size.height
        guard w > 4, h > 4 else { return }

        switch scene {
        case 2: drawBoat(&ctx, w, h, t)
        case 3: drawLamp(&ctx, w, h, t)
        case 4: drawCount(&ctx, w, h, t)
        case 5: drawKite(&ctx, w, h, t)
        case 6: drawSnowman(&ctx, w, h, t)
        default: drawUmbrella(&ctx, w, h, t)
        }

        warmth(&ctx, w, h)
        bubble(&ctx, w, h, now)
    }

    // 1 一起撑住一把伞
    private func drawUmbrella(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ t: Double) {
        ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)),
                 with: linear([Color(red: 0.137, green: 0.165, blue: 0.239),
                               Color(red: 0.243, green: 0.263, blue: 0.337),
                               Color(red: 0.420, green: 0.384, blue: 0.341)],
                              CGPoint(x: 0, y: 0), CGPoint(x: 0, y: h)))

        ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: h * 0.52)),
                 with: linear([Color(red: 1.0, green: 0.851, blue: 0.627).opacity(0.13),
                               Color(red: 1.0, green: 0.851, blue: 0.627).opacity(0)],
                              CGPoint(x: 0, y: 0), CGPoint(x: 0, y: h * 0.52)))

        let gy = h * 0.84
        ctx.fill(Path(CGRect(x: 0, y: gy, width: w, height: h - gy)),
                 with: linear([Color(red: 0.910, green: 0.875, blue: 0.961).opacity(0.04),
                               Color(red: 0.910, green: 0.875, blue: 0.961).opacity(0.20)],
                              CGPoint(x: 0, y: gy), CGPoint(x: 0, y: h)))

        let th = fitHeight(CGSize(width: w, height: h), base: h * 0.28, min: h * 0.18, availableW: w * 0.56)
        let mx = w * 0.40, ox = w * 0.60
        let charHalf = charAspect * th / 2

        var top = gy - th * 1.04
        var r = min(w * 0.42, th)
        r = max(r, w * 0.08 + charHalf * 2 + 12)
        top = max(top, r * 0.62 + 18)

        let hx = w * 0.5 + tilt * w * 0.06
        let rot = tilt * 11
        let pivotY = top + r * 0.30
        let rimY = top + r * 0.42

        ctx.drawLayer { layer in
            layer.translateBy(x: hx, y: pivotY)
            layer.rotate(by: .degrees(Double(rot)))
            layer.translateBy(x: -hx, y: -pivotY)

            var dome = Path()
            dome.move(to: CGPoint(x: hx - r, y: rimY))
            dome.addQuadCurve(to: CGPoint(x: hx + r, y: rimY),
                              control: CGPoint(x: hx, y: top - r * 0.62))
            dome.closeSubpath()
            layer.fill(dome, with: .color(Color(red: 1.0, green: 0.914, blue: 0.847)))
            layer.stroke(dome, with: .color(Color(red: 1.0, green: 0.969, blue: 0.945).opacity(0.8)),
                         lineWidth: 1.8)

            logo(&layer, center: CGPoint(x: hx, y: top - r * 0.28),
                 r: min(r * 0.52, 40))

            var rod = Path()
            rod.move(to: CGPoint(x: hx, y: rimY))
            rod.addLine(to: CGPoint(x: hx, y: gy - th * 0.22))
            layer.stroke(rod, with: .color(Color(red: 0.710, green: 0.541, blue: 0.447)),
                         style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
        }

        stand(&ctx, me, x: mx, groundY: gy, th: th)
        stand(&ctx, other, x: ox, groundY: gy, th: th)

        // 雨：伞下不落
        for i in 0..<70 {
            let seed = CGFloat(i) * 0.618
            let speed = 0.55 + CGFloat(i % 5) * 0.08
            let y = (seed * 1.37 + CGFloat(t) * speed * 0.55).truncatingRemainder(dividingBy: 1) * h
            let x = (seed * w + sin((y + seed * 300) / 80) * 2).truncatingRemainder(dividingBy: w)
            let shielded = y > top - r * 0.34 && y < gy + 8 && abs(x - hx) < r * 0.92
            if shielded { continue }
            var p = Path()
            p.move(to: CGPoint(x: x, y: y))
            p.addLine(to: CGPoint(x: x - 3, y: y + 15))
            ctx.stroke(p, with: .color(Color(red: 0.812, green: 0.878, blue: 0.961).opacity(0.33)), lineWidth: 1.1)
        }
    }

    // 2 一起把船划到对岸
    private func drawBoat(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ t: Double) {
        ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)),
                 with: linear([Color(red: 0.137, green: 0.125, blue: 0.180),
                               Color(red: 0.231, green: 0.200, blue: 0.314),
                               Color(red: 0.420, green: 0.306, blue: 0.353)],
                              CGPoint(x: 0, y: 0), CGPoint(x: 0, y: h)))

        let mxx = w * 0.76, myy = h * 0.16
        ctx.fill(Path(ellipseIn: CGRect(x: mxx - 74, y: myy - 74, width: 148, height: 148)),
                 with: radial([Color(red: 1.0, green: 0.953, blue: 0.816).opacity(0.53),
                               Color(red: 1.0, green: 0.953, blue: 0.816).opacity(0.13),
                               Color(red: 1.0, green: 0.953, blue: 0.816).opacity(0)],
                              CGPoint(x: mxx, y: myy), 0, 74))
        ctx.fill(Path(ellipseIn: CGRect(x: mxx - 22, y: myy - 22, width: 44, height: 44)),
                 with: .color(Color(red: 1.0, green: 0.965, blue: 0.863).opacity(0.67)))

        let wy = h * 0.74

        var far = Path()
        far.move(to: CGPoint(x: 0, y: wy + 6))
        for i in 0...8 {
            let fx = w * CGFloat(i) / 8
            far.addLine(to: CGPoint(x: fx, y: wy + 6 - CGFloat(abs(sin(Double(i) * 1.7))) * 24))
        }
        far.addLine(to: CGPoint(x: w, y: wy + 28))
        far.addLine(to: CGPoint(x: 0, y: wy + 28))
        far.closeSubpath()
        ctx.fill(far, with: .color(Color(red: 0.106, green: 0.090, blue: 0.141)))

        ctx.fill(Path(CGRect(x: 0, y: wy, width: w, height: h - wy)),
                 with: linear([Color(red: 0.071, green: 0.059, blue: 0.094).opacity(0.13),
                               Color(red: 0.071, green: 0.059, blue: 0.094).opacity(0.47)],
                              CGPoint(x: 0, y: wy), CGPoint(x: 0, y: h)))

        let sway = CGFloat(sin(t * 1.2)) * 4
        let cx = w * 0.5 + prog * w * 0.12
        let cy = wy + 22 + sway
        let bw = w * 0.78, bh: CGFloat = 70
        let th = fitHeight(CGSize(width: w, height: h), base: h * 0.24, min: h * 0.17, availableW: bw * 0.84)

        let seatY = cy + bh * 0.08
        sitter(&ctx, me, x: cx - bw * 0.17, y: seatY, th: th, lean: -tilt * 4, t: t)
        sitter(&ctx, other, x: cx + bw * 0.17, y: seatY, th: th, lean: tilt * 4, t: t)

        let hullTop = cy - bh * 0.22
        let hullBottom = cy + bh * 0.70
        var hull = Path()
        hull.move(to: CGPoint(x: cx - bw * 0.38, y: hullTop + bh * 0.08))
        hull.addLine(to: CGPoint(x: cx + bw * 0.38, y: hullTop + bh * 0.08))
        hull.addLine(to: CGPoint(x: cx + bw * 0.50, y: hullTop - bh * 0.05))
        hull.addLine(to: CGPoint(x: cx + bw * 0.34, y: hullBottom))
        hull.addQuadCurve(to: CGPoint(x: cx - bw * 0.34, y: hullBottom),
                          control: CGPoint(x: cx, y: hullBottom + bh * 0.10))
        hull.addLine(to: CGPoint(x: cx - bw * 0.50, y: hullTop - bh * 0.05))
        hull.closeSubpath()
        ctx.fill(hull, with: .color(Color(red: 0.604, green: 0.384, blue: 0.278)))
        ctx.stroke(hull, with: .color(Color(red: 0.878, green: 0.690, blue: 0.541)), lineWidth: 2.6)

        let cabin = CGRect(x: cx - bw * 0.32, y: hullTop + bh * 0.12,
                           width: bw * 0.64, height: cy + bh * 0.34 - (hullTop + bh * 0.12))
        ctx.fill(Path(roundedRect: cabin, cornerRadius: 14),
                 with: .color(Color(red: 0.427, green: 0.263, blue: 0.196)))

        let seat = CGRect(x: cx - bw * 0.28, y: cy + bh * 0.10,
                          width: bw * 0.56, height: bh * 0.18)
        ctx.fill(Path(roundedRect: seat, cornerRadius: 12),
                 with: .color(Color(red: 0.663, green: 0.780, blue: 0.651)))
    }

    // 3 一起把灯关掉
    private func drawLamp(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ t: Double) {
        let k = max(0, min(1, prog))
        ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)),
                 with: .color(blend((0.965, 0.906, 0.812), (0.165, 0.137, 0.200), k)))

        let lx = w * 0.5, ly = h * 0.30
        let glow = 1 - k
        if glow > 0.02 {
            ctx.fill(Path(ellipseIn: CGRect(x: lx - h * 0.52, y: ly - h * 0.52,
                                            width: h * 1.04, height: h * 1.04)),
                     with: radial([Color(red: 1.0, green: 0.906, blue: 0.722).opacity(Double(glow) * 0.47),
                                   Color(red: 1.0, green: 0.906, blue: 0.722).opacity(0)],
                                  CGPoint(x: lx, y: ly), 0, h * 0.52))
        }

        var cord = Path()
        cord.move(to: CGPoint(x: lx, y: 0))
        cord.addLine(to: CGPoint(x: lx, y: ly - 24))
        ctx.stroke(cord, with: .color(blend((0.710, 0.541, 0.447), (0.333, 0.294, 0.333), k)), lineWidth: 1.6)

        var shade = Path()
        shade.move(to: CGPoint(x: lx - 22, y: ly - 18))
        shade.addLine(to: CGPoint(x: lx + 22, y: ly - 18))
        shade.addLine(to: CGPoint(x: lx + 54, y: ly + 10))
        shade.addQuadCurve(to: CGPoint(x: lx - 54, y: ly + 10), control: CGPoint(x: lx, y: ly + 15))
        shade.closeSubpath()
        ctx.fill(shade, with: .color(blend((1.0, 0.953, 0.847), (0.420, 0.384, 0.439), k)))
        ctx.stroke(shade, with: .color(blend((0.910, 0.745, 0.690), (0.333, 0.294, 0.333), k).opacity(k > 0.5 ? 0.55 : 1)),
                   lineWidth: 1.4)

        ctx.fill(Path(ellipseIn: CGRect(x: lx - 10, y: ly + 8, width: 20, height: 20)),
                 with: .color(blend((1.0, 0.976, 0.910), (0.290, 0.263, 0.314), k)))

        let gy = h * 0.82, th = h * 0.26
        stand(&ctx, me, x: w * 0.42, groundY: gy, th: th)
        stand(&ctx, other, x: w * 0.58, groundY: gy, th: th)

        let camp = max(0, k - 0.35) / 0.65
        if camp > 0.01 {
            let gx = w * 0.5, gyy = gy - th * 0.42
            ctx.fill(Path(ellipseIn: CGRect(x: gx - th * 1.15, y: gyy - th * 1.15,
                                            width: th * 2.30, height: th * 2.30)),
                     with: radial([Color(red: 1.0, green: 0.788, blue: 0.541).opacity(Double(camp) * 0.67),
                                   Color(red: 1.0, green: 0.788, blue: 0.541).opacity(0)],
                                  CGPoint(x: gx, y: gyy), 0, th * 1.15))
        }
    }

    // 4 一起数到三
    private func drawCount(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ t: Double) {
        ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)),
                 with: linear([Color(red: 0.969, green: 0.929, blue: 0.886),
                               Color(red: 0.985, green: 0.937, blue: 0.894),
                               Color(red: 1.0, green: 0.969, blue: 0.945)],
                              CGPoint(x: 0, y: 0), CGPoint(x: 0, y: h)))

        let gy = h * 0.82, th = h * 0.28
        let mx = w * 0.38, ox = w * 0.62
        let cardW: CGFloat = 30, cardH: CGFloat = 54, gap: CGFloat = 38
        let cy = gy - th * 0.62
        let num = ["一", "二", "三"]

        for i in 0..<3 {
            let bx = w * 0.5 + CGFloat(i - 1) * gap
            let lit = max(0, min(1, prog * 3.05 - CGFloat(i)))
            ctx.fill(Path(ellipseIn: CGRect(x: bx - 42, y: cy - 42, width: 84, height: 84)),
                     with: radial([Color(red: 1.0, green: 0.843, blue: 0.604).opacity(Double(lit) * 0.30),
                                   Color(red: 1.0, green: 0.843, blue: 0.604).opacity(0)],
                                  CGPoint(x: bx, y: cy), 0, 42))

            let card = CGRect(x: bx - cardW / 2, y: cy - cardH / 2, width: cardW, height: cardH)
            ctx.fill(Path(roundedRect: card, cornerRadius: 12),
                     with: .color(blend((1.0, 1.0, 1.0), (1.0, 0.969, 0.945), lit).opacity(Double(0.13 + 0.87 * lit))))
            ctx.stroke(Path(roundedRect: card, cornerRadius: 12),
                       with: .color(blend((0.910, 0.745, 0.690), (0.910, 0.745, 0.690), lit).opacity(Double(0.33 + 0.67 * lit))),
                       lineWidth: 1.6)

            ctx.draw(Text(num[i])
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(blend((0.549, 0.486, 0.455), (0.290, 0.247, 0.227), lit)),
                     at: CGPoint(x: bx, y: cy), anchor: .center)
        }

        stand(&ctx, me, x: mx, groundY: gy, th: th)
        stand(&ctx, other, x: ox, groundY: gy, th: th)
    }

    // 5 一起把风筝放起来
    private func drawKite(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ t: Double) {
        ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)),
                 with: linear([Color(red: 0.733, green: 0.863, blue: 0.949),
                               Color(red: 0.914, green: 0.949, blue: 0.957),
                               Color(red: 0.969, green: 0.937, blue: 0.875)],
                              CGPoint(x: 0, y: 0), CGPoint(x: 0, y: h)))

        let gy = h * 0.82
        let th = fitHeight(CGSize(width: w, height: h), base: h * 0.26, min: h * 0.18, availableW: w * 0.56)
        let mx = w * 0.40, ox = w * 0.60

        let kx = w * 0.5 + tilt * w * 0.10
        let ky = h * 0.68 - h * 0.40 * prog + CGFloat(sin(t * 1.6)) * 3
        let kw = max(42, min(w * 0.18, th * 0.42))
        let kh = kw * 1.18

        var kite = Path()
        kite.move(to: CGPoint(x: kx, y: ky - kh))
        kite.addLine(to: CGPoint(x: kx + kw, y: ky))
        kite.addLine(to: CGPoint(x: kx, y: ky + kh))
        kite.addLine(to: CGPoint(x: kx - kw, y: ky))
        kite.closeSubpath()
        ctx.fill(kite, with: .color(Color(red: 0.910, green: 0.537, blue: 0.478)))

        var cross = Path()
        cross.move(to: CGPoint(x: kx, y: ky - kh))
        cross.addLine(to: CGPoint(x: kx, y: ky + kh))
        cross.move(to: CGPoint(x: kx - kw, y: ky))
        cross.addLine(to: CGPoint(x: kx + kw, y: ky))
        ctx.stroke(cross, with: .color(Color(red: 1.0, green: 0.969, blue: 0.945).opacity(0.8)), lineWidth: 1.8)

        logo(&ctx, center: CGPoint(x: kx, y: ky), r: max(30, kw * 0.62))

        var line = Path()
        line.move(to: CGPoint(x: (mx + ox) / 2, y: gy - th * 0.45))
        line.addLine(to: CGPoint(x: kx, y: ky + kh))
        ctx.stroke(line, with: .color(Color(red: 0.235, green: 0.227, blue: 0.275).opacity(0.33)), lineWidth: 1.2)

        stand(&ctx, me, x: mx, groundY: gy, th: th)
        stand(&ctx, other, x: ox, groundY: gy, th: th)
    }

    // 6 一起堆个雪人
    private func drawSnowman(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ t: Double) {
        ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)),
                 with: linear([Color(red: 0.843, green: 0.890, blue: 0.925),
                               Color(red: 0.929, green: 0.945, blue: 0.953),
                               Color(red: 0.984, green: 0.969, blue: 0.941)],
                              CGPoint(x: 0, y: 0), CGPoint(x: 0, y: h)))

        let gy = h * 0.80
        var ground = Path()
        ground.move(to: CGPoint(x: 0, y: gy))
        ground.addQuadCurve(to: CGPoint(x: w * 0.55, y: gy - 6), control: CGPoint(x: w * 0.3, y: gy - 24))
        ground.addQuadCurve(to: CGPoint(x: w, y: gy - 14), control: CGPoint(x: w * 0.8, y: gy + 12))
        ground.addLine(to: CGPoint(x: w, y: h))
        ground.addLine(to: CGPoint(x: 0, y: h))
        ground.closeSubpath()
        ctx.fill(ground, with: .color(.white))

        let cx = w * 0.5 + tilt * w * 0.04
        let k = max(0, min(1, prog))
        let bodyR = h * 0.05 + h * 0.055 * k
        let headR = h * 0.032 + h * 0.030 * k
        let bodyY = gy - bodyR * 0.9
        let headY = gy - bodyR * 1.9 - headR * 0.7

        ctx.fill(Path(ellipseIn: CGRect(x: cx - bodyR * 1.05, y: bodyY + bodyR * 0.55,
                                        width: bodyR * 2.10, height: bodyR * 0.40)),
                 with: .color(Color(red: 0.847, green: 0.780, blue: 0.847).opacity(0.13)))
        ctx.fill(Path(ellipseIn: CGRect(x: cx - bodyR, y: bodyY - bodyR,
                                        width: bodyR * 2, height: bodyR * 2)), with: .color(.white))
        ctx.fill(Path(ellipseIn: CGRect(x: cx - headR, y: headY - headR,
                                        width: headR * 2, height: headR * 2)), with: .color(.white))

        if k > 0.72 {
            var arms = Path()
            arms.move(to: CGPoint(x: cx - bodyR * 0.82, y: bodyY - bodyR * 0.10))
            arms.addLine(to: CGPoint(x: cx - bodyR * 1.22, y: bodyY - bodyR * 0.36))
            arms.move(to: CGPoint(x: cx + bodyR * 0.82, y: bodyY - bodyR * 0.10))
            arms.addLine(to: CGPoint(x: cx + bodyR * 1.22, y: bodyY - bodyR * 0.36))
            ctx.stroke(arms, with: .color(Color(red: 0.541, green: 0.384, blue: 0.282)),
                       style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
        }
        if k > 0.88 {
            ctx.fill(Path(roundedRect: CGRect(x: cx - headR * 0.46, y: headY - headR * 1.30,
                                              width: headR * 0.92, height: headR * 0.96), cornerRadius: 3),
                     with: .color(Color(red: 0.290, green: 0.247, blue: 0.227)))
            ctx.fill(Path(roundedRect: CGRect(x: cx - headR * 0.72, y: headY - headR * 0.42,
                                              width: headR * 1.44, height: headR * 0.18), cornerRadius: 3),
                     with: .color(Color(red: 0.290, green: 0.247, blue: 0.227)))
        }
        if k > 0.30 {
            for dx in [-headR * 0.34, headR * 0.34] {
                ctx.fill(Path(ellipseIn: CGRect(x: cx + dx - 2.4, y: headY - headR * 0.15 - 2.4,
                                                width: 4.8, height: 4.8)),
                         with: .color(Color(red: 0.290, green: 0.247, blue: 0.227)))
            }
        }
        if k > 0.50 {
            ctx.fill(Path(ellipseIn: CGRect(x: cx - 3, y: headY + headR * 0.24 - 3, width: 6, height: 6)),
                     with: .color(Color(red: 0.910, green: 0.537, blue: 0.478)))
        }
        if k > 0.70 {
            var nose = Path()
            nose.move(to: CGPoint(x: cx, y: headY + headR * 0.12))
            nose.addLine(to: CGPoint(x: cx + headR * 0.62, y: headY + headR * 0.26))
            nose.addLine(to: CGPoint(x: cx, y: headY + headR * 0.34))
            nose.closeSubpath()
            ctx.fill(nose, with: .color(Color(red: 0.710, green: 0.396, blue: 0.114)))
        }
        if k > 0.85 {
            ctx.fill(Path(roundedRect: CGRect(x: cx - headR * 0.9, y: headY + headR * 0.55,
                                              width: headR * 1.8, height: headR * 0.25), cornerRadius: 4),
                     with: .color(Color(red: 0.910, green: 0.663, blue: 0.635)))
        }

        let th = h * 0.24
        stand(&ctx, me, x: w * 0.36, groundY: gy + 4, th: th)
        stand(&ctx, other, x: w * 0.64, groundY: gy + 4, th: th)

        for i in 0..<48 {
            let seed = CGFloat(i) * 0.618
            let speed = 0.35 + CGFloat(i % 5) * 0.10
            let y = (seed * 1.71 + CGFloat(t) * speed * 0.10).truncatingRemainder(dividingBy: 1) * h
            var x = (seed * w + sin(t * 0.6 + Double(seed) * 12) * 16).truncatingRemainder(dividingBy: w)
            if x < 0 { x += w }
            var p = Path()
            p.move(to: CGPoint(x: x, y: y))
            p.addLine(to: CGPoint(x: x - 2, y: y + 5))
            ctx.stroke(p, with: .color(.white.opacity(0.60)), lineWidth: 1.1)
        }
    }

    // 底部一层很淡的暖光，随进度变亮
    private func warmth(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat) {
        guard prog > 0.02 else { return }
        let a = Double(prog) * 0.11
        ctx.fill(Path(CGRect(x: 0, y: h * 0.72, width: w, height: h * 0.28)),
                 with: linear([Color(red: 1.0, green: 0.847, blue: 0.627).opacity(0),
                               Color(red: 1.0, green: 0.847, blue: 0.627).opacity(a)],
                              CGPoint(x: 0, y: h * 0.72), CGPoint(x: 0, y: h)))
    }

    // MARK: 气泡

    private func bubble(_ ctx: inout GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ now: TimeInterval) {
        var s: String
        var y: CGFloat
        var dark: Bool
        switch scene {
        case 2:
            s = "两个人一起点，桨才划得动"; y = h * 0.30; dark = true
        case 3:
            s = "一起点，灯才会一点点暗"; y = h * 0.44; dark = true
        case 4:
            s = "一起点，数到三"; y = h * 0.30; dark = true
        case 5:
            s = "一起点，线才拉得起来"; y = h * 0.15; dark = false
        case 6:
            s = "相同节奏点屏幕，雪人才能成型；太快、太慢或乱节奏都不会成"; y = h * 0.30; dark = false
        default:
            s = "连点屏幕，伞就歪向点得快的人"; y = h * 0.30; dark = true
        }

        var alpha: Double = 0
        if done {
            s = "（做完了。）"
            let k = now - doneAt
            if k < 0.35 { alpha = k / 0.35 }
            else if k < 2.0 { alpha = 1 }
            else { alpha = max(0, 1 - (k - 2.0) / 0.8) }
        } else if let nat = narText, now - narAt < 2.6 {
            s = nat
            let k = now - narAt
            if k < 0.3 { alpha = k / 0.3 }
            else if k < 1.9 { alpha = 1 }
            else { alpha = max(0, 1 - (k - 1.9) / 0.7) }
        } else if bubbleShownAt > 0 && now - bubbleShownAt < 3.0 {
            let age = now - bubbleShownAt
            alpha = min(1, age / 0.3)
            if age > 2.5 { alpha = max(0, 1 - (age - 2.5) / 0.5) }
        } else {
            return
        }
        if alpha <= 0.02 { return }

        var size: CGFloat = 13.5
        let maxW = w * 0.80
        var tw = measure(s, size)
        if tw > maxW * 0.82 {
            size = size * (maxW * 0.82) / tw
            tw = measure(s, size)
        }
        let padH: CGFloat = 15, padV: CGFloat = 9
        let bw = min(maxW, tw + padH * 2)
        let bh = size * 1.25 + padV * 2
        let left = (w - bw) / 2
        let top = y - bh / 2

        let bgColor = dark
            ? Color(red: 0.973, green: 0.953, blue: 0.914).opacity(alpha * 0.96)
            : Color(red: 0.227, green: 0.200, blue: 0.267).opacity(alpha * 0.96)

        let shadow = CGRect(x: left, y: top + 3, width: bw, height: bh)
        ctx.fill(Path(roundedRect: shadow, cornerRadius: bh / 2), with: .color(.black.opacity(alpha * 0.16)))
        let rect = CGRect(x: left, y: top, width: bw, height: bh)
        ctx.fill(Path(roundedRect: rect, cornerRadius: bh / 2), with: .color(bgColor))

        var tail = Path()
        tail.move(to: CGPoint(x: w / 2 - 6, y: top + bh - 1))
        tail.addLine(to: CGPoint(x: w / 2 + 6, y: top + bh - 1))
        tail.addLine(to: CGPoint(x: w / 2, y: top + bh + 7))
        tail.closeSubpath()
        ctx.fill(tail, with: .color(bgColor))

        let fg = dark
            ? Color(red: 0.227, green: 0.200, blue: 0.267)
            : Color(red: 0.976, green: 0.957, blue: 0.918)
        ctx.draw(Text(s)
                    .font(.system(size: size))
                    .foregroundColor(fg.opacity(alpha)),
                 at: CGPoint(x: w / 2, y: y), anchor: .center)
    }

    private func measure(_ s: String, _ size: CGFloat) -> CGFloat {
        (s as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: size)]).width
    }
}

