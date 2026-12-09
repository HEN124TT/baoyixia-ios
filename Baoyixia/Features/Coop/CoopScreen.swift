//
//  CoopScreen.swift
//  抱一下 · iOS
//
//  一起玩：一屏一把伞，两个兜帽小人，谁也不用动。
//  点一下伞会歪一下；点够几下，它会说「（做完了。）」，说完就收，不一直挂着。
//  右上角「先走了」离开——颜色要压得住雨，浅底看不清等于没有。
//

import SwiftUI

struct CoopScreen: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var taps = 0
    @State private var caption = "（两个人挤在一把伞下。）"
    @State private var tilt: Double = 0
    @State private var doneOn = false
    @State private var leaving = false
    @State private var captionSeed = 0

    private let midLines = [
        "（雨点打在伞面上，声音很密。）",
        "（他把伞往你这边偏了一点。）",
        "（你的肩膀还是湿了一点，他没发现。）",
        "（两个人都没说话，只是站着。）",
        "（伞下比外面暖一点。）",
        "（他把伞柄换了个手。）"
    ]

    var body: some View {
        ZStack {
            CoopCanvas(tilt: tilt, reduceMotion: reduceMotion)
                .ignoresSafeArea()

            Color.clear
                .contentShape(Rectangle())
                .ignoresSafeArea()
                .onTapGesture { tap() }

            // 旁白
            VStack {
                Text(caption)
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
                    .padding(.top, 8)
                Spacer()
            }
            .padding(.horizontal, 16)

            // 返回 / 先走了
            VStack {
                HStack {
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

                    Spacer()

                    Button {
                        leave()
                    } label: {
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
        .onAppear { AudioPlayer.shared.startBGMScene() }
        .edgeBack { leave() }
    }

    // MARK: - 点一下

    private func tap() {
        guard !leaving else { return }
        Haptics.tap()
        taps += 1

        withAnimation(.spring(response: 0.45, dampingFraction: 0.5)) {
            tilt = taps % 2 == 0 ? -1 : 1
        }
        // 很快回正
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            withAnimation(.easeInOut(duration: 0.35)) { tilt = 0 }
        }

        if taps >= 4 && !doneOn {
            doneOn = true
            caption = "（做完了。）"
            captionSeed += 1
            // 停 2 秒，再用 0.8 秒淡出，不留一条挂在上面
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeInOut(duration: 0.8)) { doneOn = false }
                caption = midLines.randomElement() ?? ""
                captionSeed += 1
            }
        } else if taps < 4 {
            caption = midLines.randomElement() ?? caption
            captionSeed += 1
        }
    }

    private func leave() {
        guard !leaving else { return }
        leaving = true
        Haptics.success()
        withAnimation(.easeInOut(duration: 0.5)) { doneOn = false }
        app.endHug()
    }
}

// MARK: - 画布

private struct CoopCanvas: View {
    let tilt: Double
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 1.0 / 8 : 1.0 / 60,
                                paused: reduceMotion)) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                draw(ctx: &ctx, size: size, t: t)
            }
        }
        .background(Color(red: 0.62, green: 0.64, blue: 0.67))
    }

    private func draw(ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let cx = w / 2

        // 天与地
        var sky = Path()
        sky.addRect(CGRect(origin: .zero, size: size))
        ctx.fill(sky,
                 with: .linearGradient(Gradient(colors: [
                    Color(red: 0.52, green: 0.55, blue: 0.60),
                    Color(red: 0.70, green: 0.71, blue: 0.73)
                 ]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.72)))

        // 地面一点暖光，不要一条硬横线
        var ground = Path()
        ground.addRect(CGRect(x: 0, y: h * 0.78, width: w, height: h * 0.22))
        ctx.fill(ground,
                 with: .linearGradient(Gradient(colors: [
                    Color(red: 0.80, green: 0.78, blue: 0.75).opacity(0.0),
                    Color(red: 0.86, green: 0.80, blue: 0.72).opacity(0.42)
                 ]), startPoint: CGPoint(x: 0, y: h * 0.78), endPoint: CGPoint(x: 0, y: h)))

        // 雨（短斜线）
        for i in 0..<46 {
            let seed = Double(i) * 0.618
            let speed = 0.22 + Double(i % 5) * 0.03
            let px = (seed + sin(t * 0.5 + seed * 6) * 0.012).truncatingRemainder(dividingBy: 1)
            let py = ((seed * 1.37 + t * speed).truncatingRemainder(dividingBy: 1))
            let x = CGFloat(px) * w
            let y = CGFloat(py) * h * 0.86
            var p = Path()
            p.move(to: CGPoint(x: x, y: y))
            p.addLine(to: CGPoint(x: x - 4, y: y + 16))
            ctx.stroke(p, with: .color(.white.opacity(0.30)), lineWidth: 1.2)
        }

        // 两个人（先画人，再画伞，伞面盖在头顶上）
        let footY = h * 0.80
        let bodyH = h * 0.24
        let gap = w * 0.105

        drawHooded(ctx: &ctx, x: cx - gap, footY: footY, bodyH: bodyH, t: t, seed: 1)
        drawHooded(ctx: &ctx, x: cx + gap, footY: footY, bodyH: bodyH, t: t, seed: 2)

        // 伞
        let tiltRad = CGFloat(tilt) * 0.055
        let apex = CGPoint(x: cx + CGFloat(tilt) * w * 0.012, y: h * 0.50)
        let r = w * 0.40

        var dome = Path()
        dome.addArc(center: CGPoint(x: apex.x, y: apex.y + r * 0.22),
                    radius: r,
                    startAngle: .degrees(200), endAngle: .degrees(340), clockwise: false)
        ctx.fill(dome, with: .color(Color(red: 0.93, green: 0.94, blue: 0.96)))
        ctx.stroke(dome, with: .color(Color(red: 0.75, green: 0.78, blue: 0.83)), lineWidth: 1.4)

        // 伞柄
        var handle = Path()
        handle.move(to: CGPoint(x: apex.x, y: apex.y + r * 0.14))
        handle.addLine(to: CGPoint(x: apex.x + sin(tiltRad) * 10, y: footY + bodyH * 0.10))
        ctx.stroke(handle, with: .color(Color(red: 0.34, green: 0.34, blue: 0.36)), lineWidth: 2.2)
    }

    private func drawHooded(ctx: inout GraphicsContext, x: CGFloat, footY: CGFloat,
                            bodyH: CGFloat, t: Double, seed: Double) {
        let breathe = CGFloat(sin(t / 2.2 + seed * 1.7)) * bodyH * 0.012
        let wdt = bodyH * 0.62

        // 斗篷（下摆）
        var cloak = Path()
        cloak.move(to: CGPoint(x: x - wdt * 0.55, y: footY + breathe))
        cloak.addQuadCurve(to: CGPoint(x: x + wdt * 0.55, y: footY + breathe),
                           control: CGPoint(x: x, y: footY - bodyH * 0.10 + breathe))
        cloak.addLine(to: CGPoint(x: x + wdt * 0.40, y: footY - bodyH * 0.62 + breathe))
        cloak.addQuadCurve(to: CGPoint(x: x - wdt * 0.40, y: footY - bodyH * 0.62 + breathe),
                           control: CGPoint(x: x, y: footY - bodyH * 0.86 + breathe))
        cloak.closeSubpath()
        ctx.fill(cloak, with: .color(Color(red: 0.20, green: 0.19, blue: 0.30)))

        // 兜帽
        var hood = Path()
        hood.addEllipse(in: CGRect(x: x - wdt * 0.34, y: footY - bodyH * 0.86 + breathe,
                                   width: wdt * 0.68, height: bodyH * 0.36))
        ctx.fill(hood, with: .color(Color(red: 0.17, green: 0.16, blue: 0.27)))

        // 眼睛
        for dx in [-wdt * 0.13, wdt * 0.13] {
            var eye = Path()
            eye.addEllipse(in: CGRect(x: x + dx - 3, y: footY - bodyH * 0.70 + breathe,
                                      width: 6, height: 5))
            ctx.fill(eye, with: .color(Color(red: 1.0, green: 0.90, blue: 0.62)))
        }
    }
}
