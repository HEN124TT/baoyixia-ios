//
//  CanvasView.swift
//  抱一下 · iOS
//
//  绘图引擎：CoreGraphics 直接画，对应安卓的 HugView。
//  设计原则：
//   1. 所有坐标都按「画布宽高的百分比」算，所以任何 iPhone 尺寸都不走形；
//   2. 背景用 assets 里的场景插画，cover 铺满；
//   3. 人物用立绘 png（透明底），B 侧水平镜像，两人永远面对面；
//   4. 坐姿场景（96/98/101）换坐姿立绘，先画台体再画人，腿压在台沿前面。
//

import UIKit

final class CanvasView: UIView {

    // MARK: - 输入

    var scene: Int = 1 {
        didSet {
            spec = SceneTable.spec(scene)
            setNeedsDisplay()
        }
    }
    var meImage: UIImage?
    var partnerImage: UIImage?
    var meSit: UIImage?
    var partnerSit: UIImage?
    var mePetImage: UIImage?
    var partnerPetImage: UIImage?

    /// 摇一摇时的整体晃动（0.45 秒衰减）
    private var shakeStart: CFTimeInterval = -10
    func shake() {
        shakeStart = CACurrentMediaTime()
        setNeedsDisplay()
    }

    /// 是否循环播放动效
    var animated: Bool = true {
        didSet { animated ? startLoop() : stopLoop() }
    }

    private var spec = SceneTable.spec(1)
    private var link: CADisplayLink?
    private var t0: CFTimeInterval = 0
    private var bgCache: [String: UIImage] = [:]

    // MARK: - 生命周期

    override init(frame: CGRect) {
        super.init(frame: frame)
        common()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        common()
    }

    private func common() {
        backgroundColor = .clear
        isOpaque = false
        contentMode = .redraw
        isUserInteractionEnabled = false
        spec = SceneTable.spec(scene)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil && animated { startLoop() } else { stopLoop() }
    }

    func startLoop() {
        guard link == nil, window != nil else { return }
        t0 = CACurrentMediaTime()
        let l = CADisplayLink(target: self, selector: #selector(tick))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        l.add(to: .main, forMode: .common)
        link = l
    }

    func stopLoop() {
        link?.invalidate()
        link = nil
    }

    @objc private func tick() { setNeedsDisplay() }

    // MARK: - 绘制

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let w = bounds.width, h = bounds.height
        guard w > 1, h > 1 else { return }

        let t: CGFloat = animated ? CGFloat(CACurrentMediaTime() - t0) : 0

        drawBackground(ctx, w: w, h: h)

        // —— 人物布局（与安卓一致）——
        let fsize: CGFloat = 0.97
        let thA = h * spec.tA * fsize
        let thB = h * spec.tB * fsize
        let botA = h * spec.bA
        let botB = h * spec.bB

        let sit = spec.isSit
        let picA = (sit ? meSit : nil) ?? meImage
        let picB = (sit ? partnerSit : nil) ?? partnerImage

        let aw = width(of: picA, height: thA)
        let bw = width(of: picB, height: thB)

        // 排版兜底（与安卓 1.0.22 同规则）：两个人加起来不许超过一屏，单个也不许高过半屏
        // 外星人这类又宽又圆的立绘，原来会糊住整块屏幕、把对方压没
        var fitA = thA, fitB = thB, fitAw = aw, fitBw = bw
        let room = w * 0.94
        if fitAw + fitBw > room {
            let k = room / (fitAw + fitBw)
            fitA *= k; fitB *= k; fitAw *= k; fitBw *= k
        }
        let maxTH = h * 0.50
        if fitA > maxTH { fitAw *= maxTH / fitA; fitA = maxTH }
        if fitB > maxTH { fitBw *= maxTH / fitB; fitB = maxTH }

        var gapK: CGFloat = 0.30
        if scene == 64 { gapK = 0.22 }
        if sit { gapK = 0.42 }
        let minW = min(fitAw, fitBw)
        let cx = w / 2
        let ax = cx - minW * gapK
        let bx = cx + minW * gapK

        if sit {
            drawSitBase(ctx, w: w, h: h, ax: ax, bx: bx, botA: botA, botB: botB,
                        thA: fitA, thB: fitB, aw: fitAw, bw: fitBw)
        }

        // 轻微呼吸（幅度很小，避免"一上一下"的假交互）
        let bobA = sin(t / 1.9) * h * 0.0035
        let bobB = sin(t / 2.2 + 1.1) * h * 0.0035

        // 摇一摇：整体左右晃一下
        let since = CGFloat(CACurrentMediaTime() - shakeStart)
        let sway: CGFloat = since < 0.45 ? sin(since * 34) * w * 0.012 * (1 - since / 0.45) : 0

        drawPerson(ctx, image: picA, x: ax + sway, bottom: botA + bobA, height: fitA, width: fitAw,
                   lean: spec.leanA, flip: false, sit: sit)
        drawPerson(ctx, image: picB, x: bx + sway, bottom: botB + bobB, height: fitB, width: fitBw,
                   lean: spec.leanB, flip: true, sit: sit)

        // 宠物（只在提到宠物的那些场景里出现，站在主人脚边）
        drawPets(ctx, w: w, h: h, ax: ax + sway, bx: bx + sway,
                 botA: botA, botB: botB, aw: fitAw, bw: fitBw, thA: fitA, thB: fitB)

        // —— 场景小动效 ——
        drawSceneMotion(ctx, t: t, w: w, h: h, ax: ax, bx: bx, botA: botA, botB: botB,
                        thA: fitA, thB: fitB, aw: fitAw, bw: fitBw)

        // —— 中间那颗心 ——
        drawHeart(ctx, t: t, w: w, h: h, cx: cx, cy: min(botA, botB) - min(fitA, fitB) * 0.56)

        // —— 顶部渐隐，保证文字永远看得清 ——
        drawTopScrim(ctx, w: w, h: h)
    }

    // MARK: - 背景

    private func drawBackground(_ ctx: CGContext, w: CGFloat, h: CGFloat) {
        let name = spec.bg
        let img: UIImage?
        if let cached = bgCache[name] {
            img = cached
        } else {
            img = UIImage(named: name)
            if let img { bgCache[name] = img }
        }
        guard let img else {
            ctx.setFillColor(UIColor(red: 0.99, green: 0.97, blue: 0.93, alpha: 1).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
            return
        }
        let k = max(w / img.size.width, h / img.size.height)
        let dw = img.size.width * k, dh = img.size.height * k
        img.draw(in: CGRect(x: (w - dw) / 2, y: (h - dh) / 2, width: dw, height: dh))
    }

    private func drawTopScrim(_ ctx: CGContext, w: CGFloat, h: CGFloat) {
        let colors = [UIColor(white: 0, alpha: 0.34).cgColor,
                      UIColor(white: 0, alpha: 0).cgColor] as CFArray
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: colors, locations: [0, 1]) {
            ctx.saveGState()
            ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 0),
                                   end: CGPoint(x: 0, y: h * 0.30), options: [])
            ctx.restoreGState()
        }
    }

    // MARK: - 人物

    private func width(of image: UIImage?, height: CGFloat) -> CGFloat {
        guard let image, image.size.height > 0 else { return height * 0.42 }
        return image.size.width * (height / image.size.height)
    }

    private func drawPerson(_ ctx: CGContext, image: UIImage?, x: CGFloat, bottom: CGFloat,
                            height: CGFloat, width: CGFloat, lean: CGFloat,
                            flip: Bool, sit: Bool) {
        guard let image else { return }
        ctx.saveGState()
        // 脚底贴 bottom，围绕脚底做旋转（lean 为度数，往对方方向倾）
        ctx.translateBy(x: x, y: bottom)
        ctx.rotate(by: (lean + (flip ? -lean * 2 : 0)) * .pi / 180)
        if flip { ctx.scaleBy(x: -1, y: 1) }
        let rect = CGRect(x: -width / 2, y: -height, width: width, height: height)
        image.draw(in: rect)
        ctx.restoreGState()
    }

    // MARK: - 坐姿台体（96 石阶 / 98 课桌 / 101 便利店柜台）

    private func drawSitBase(_ ctx: CGContext, w: CGFloat, h: CGFloat,
                             ax: CGFloat, bx: CGFloat, botA: CGFloat, botB: CGFloat,
                             thA: CGFloat, thB: CGFloat, aw: CGFloat, bw: CGFloat) {
        let top = botA - thA * 0.38
        let cx = (ax + bx) / 2
        let platW = min(w * 0.96, max((aw + bw) / 2 * 3.2, w * 0.52))
        let xL = max(0, cx - platW / 2), xR = min(w, cx + platW / 2)
        let capH = thA * 0.030

        switch scene {
        case 96:   // 神社石阶：五级，带石缝与苔
            fillV(ctx, xL, top, xR, h, UIColor(red: 0.545, green: 0.506, blue: 0.467, alpha: 1),
                  UIColor(red: 0.467, green: 0.431, blue: 0.400, alpha: 1))
            let cols: [(CGFloat, CGFloat, CGFloat)] = [
                (0.772, 0.725, 0.659), (0.706, 0.659, 0.592), (0.635, 0.588, 0.525),
                (0.561, 0.518, 0.467), (0.510, 0.471, 0.435)
            ]
            var y = top
            for i in 0..<5 where y < h {
                let hh = thA * 0.060 + CGFloat(i) * thA * 0.016
                let ye = min(h, y + hh)
                ctx.setFillColor(UIColor(red: cols[i].0, green: cols[i].1,
                                         blue: cols[i].2, alpha: 1).cgColor)
                ctx.fill(CGRect(x: xL, y: y, width: xR - xL, height: ye - y))
                ctx.setFillColor(UIColor(white: 1, alpha: 0.20).cgColor)
                ctx.fill(CGRect(x: xL, y: y, width: xR - xL, height: 1.5))
                // 石缝
                ctx.setFillColor(UIColor(white: 0, alpha: 0.18).cgColor)
                for k in 0..<3 {
                    let sx = xL + platW * (CGFloat(k) + 0.5 * CGFloat(i % 2)) / 3
                    ctx.fill(CGRect(x: sx, y: y + 2, width: 1.4, height: max(0, ye - y - 4)))
                }
                ctx.setFillColor(UIColor(white: 0, alpha: 0.22).cgColor)
                ctx.fill(CGRect(x: xL, y: ye - 2, width: xR - xL, height: 2))
                y = ye
            }
            ctx.setFillColor(UIColor(red: 0.42, green: 0.55, blue: 0.36, alpha: 0.28).cgColor)
            for i in 0..<5 {
                let bx0 = xL + platW * (CGFloat(i) * 0.22 + 0.04).truncatingRemainder(dividingBy: 0.9)
                let by0 = top + CGFloat(i % 4) * thA * 0.07 + thA * 0.03
                ctx.fillEllipse(in: CGRect(x: bx0, y: by0,
                                           width: platW * 0.15, height: thA * 0.018))
            }

        case 98:   // 课桌：桌面 + 两条腿 + 横撑，桌下透出教室
            fillV(ctx, xL, top, xR, top + capH * 1.25,
                  UIColor(red: 0.851, green: 0.725, blue: 0.557, alpha: 1),
                  UIColor(red: 0.686, green: 0.541, blue: 0.369, alpha: 1))
            ctx.setFillColor(UIColor(red: 1, green: 0.941, blue: 0.839, alpha: 0.65).cgColor)
            ctx.fill(CGRect(x: xL + 2, y: top, width: xR - xL - 4, height: 2))
            ctx.setFillColor(UIColor(white: 0, alpha: 0.38).cgColor)
            ctx.fill(CGRect(x: xL, y: top + capH * 1.25 - 2, width: xR - xL, height: 2))
            let lw = thA * 0.030
            fillV(ctx, xL + platW * 0.14, top + capH * 1.25, xL + platW * 0.14 + lw, h,
                  UIColor(red: 0.780, green: 0.643, blue: 0.478, alpha: 1),
                  UIColor(red: 0.506, green: 0.380, blue: 0.247, alpha: 1))
            fillV(ctx, xR - platW * 0.14 - lw, top + capH * 1.25, xR - platW * 0.14, h,
                  UIColor(red: 0.780, green: 0.643, blue: 0.478, alpha: 1),
                  UIColor(red: 0.506, green: 0.380, blue: 0.247, alpha: 1))
            ctx.setFillColor(UIColor(red: 0.722, green: 0.576, blue: 0.400, alpha: 1).cgColor)
            ctx.fill(CGRect(x: xL + platW * 0.14, y: top + thA * 0.17,
                            width: platW * 0.72, height: 3.5))
            ctx.setFillColor(UIColor(white: 0, alpha: 0.20).cgColor)
            ctx.fill(CGRect(x: xL + platW * 0.14, y: top + thA * 0.17 + 3.5,
                            width: platW * 0.72, height: 1.8))

        case 101:  // 便利店柜台：浅色台面 + 玻璃柜身 + 门框 + 暖光
            fillV(ctx, xL, top, xR, top + capH * 1.15,
                  UIColor(red: 0.914, green: 0.937, blue: 0.957, alpha: 1),
                  UIColor(red: 0.761, green: 0.800, blue: 0.839, alpha: 1))
            ctx.setFillColor(UIColor(white: 1, alpha: 0.70).cgColor)
            ctx.fill(CGRect(x: xL + 1, y: top, width: xR - xL - 2, height: 1.6))
            ctx.setFillColor(UIColor(white: 0, alpha: 0.27).cgColor)
            ctx.fill(CGRect(x: xL, y: top + capH * 1.15 - 1.6, width: xR - xL, height: 1.6))
            fillV(ctx, xL, top + capH * 1.15, xR, h,
                  UIColor(red: 0.682, green: 0.737, blue: 0.792, alpha: 1),
                  UIColor(red: 0.290, green: 0.341, blue: 0.396, alpha: 1))
            // 柜里暖光
            ctx.setFillColor(UIColor(red: 1, green: 0.914, blue: 0.714, alpha: 0.35).cgColor)
            ctx.fill(CGRect(x: xL + platW * 0.30, y: top + capH * 3.2,
                            width: platW * 0.36, height: capH * 2.2))
            // 玻璃反光
            ctx.setFillColor(UIColor(white: 1, alpha: 0.20).cgColor)
            ctx.fill(CGRect(x: xL + platW * 0.08, y: top + capH * 1.15,
                            width: platW * 0.08, height: h - top - thA * 0.09))
            // 门框
            ctx.setFillColor(UIColor(red: 0.208, green: 0.251, blue: 0.282, alpha: 0.33).cgColor)
            for i in 0...3 {
                let mx = xL + platW * CGFloat(i) / 3
                ctx.fill(CGRect(x: mx - 1.6, y: top + capH * 1.15,
                                width: 3.2, height: h - top - thA * 0.09))
            }
            // 踢脚
            ctx.setFillColor(UIColor(red: 0.165, green: 0.200, blue: 0.231, alpha: 0.48).cgColor)
            ctx.fill(CGRect(x: xL, y: h - thA * 0.09, width: xR - xL, height: thA * 0.09))

        default:
            break
        }
    }

    /// 竖向渐变填充
    private func fillV(_ ctx: CGContext, _ x0: CGFloat, _ y0: CGFloat,
                       _ x1: CGFloat, _ y1: CGFloat, _ c0: UIColor, _ c1: UIColor) {
        guard x1 > x0, y1 > y0 else { return }
        let colors = [c0.cgColor, c1.cgColor] as CFArray
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: colors, locations: [0, 1]) {
            ctx.saveGState()
            ctx.clip(to: CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0))
            ctx.drawLinearGradient(g, start: CGPoint(x: x0, y: y0),
                                   end: CGPoint(x: x0, y: y1), options: [])
            ctx.restoreGState()
        }
    }

    // MARK: - 宠物

    /// 只在「画面里真的有宠物」的场景出现，别每一幕都塞两只，会很吵
    private let petScenes: Set<Int> = [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16,
                                       20, 21, 22, 23, 24, 30, 31, 37, 38, 99]

    private func drawPets(_ ctx: CGContext, w: CGFloat, h: CGFloat,
                          ax: CGFloat, bx: CGFloat, botA: CGFloat, botB: CGFloat,
                          aw: CGFloat, bw: CGFloat, thA: CGFloat, thB: CGFloat) {
        guard petScenes.contains(scene) else { return }
        let ph = min(h * 0.15, h * 0.20)

        if let img = mePetImage {
            let pw = width(of: img, height: ph)
            let x = min(max(pw / 2 + 6, ax + aw * 0.28), w - pw / 2 - 6)
            drawPet(ctx, image: img, x: x, bottom: min(h - 2, botA + 2), height: ph, flip: false)
        }
        if let img = partnerPetImage {
            let pw = width(of: img, height: ph)
            let x = min(max(pw / 2 + 6, bx - bw * 0.28), w - pw / 2 - 6)
            drawPet(ctx, image: img, x: x, bottom: min(h - 2, botB + 2), height: ph, flip: true)
        }
    }

    private func drawPet(_ ctx: CGContext, image: UIImage?, x: CGFloat, bottom: CGFloat,
                         height: CGFloat, flip: Bool) {
        guard let image else { return }
        let wd = width(of: image, height: height)
        ctx.saveGState()
        ctx.translateBy(x: x, y: bottom)
        if flip { ctx.scaleBy(x: -1, y: 1) }
        image.draw(in: CGRect(x: -wd / 2, y: -height, width: wd, height: height))
        ctx.restoreGState()
    }

    // MARK: - 场景小动效（按场景号，只做"点睛"，不喧宾夺主）

    private func drawSceneMotion(_ ctx: CGContext, t: CGFloat, w: CGFloat, h: CGFloat,
                                 ax: CGFloat, bx: CGFloat, botA: CGFloat, botB: CGFloat,
                                 thA: CGFloat, thB: CGFloat, aw: CGFloat, bw: CGFloat) {
        switch scene {
        case 91:   // 纸飞机
            let k = phase(t, period: 5.2)
            guard k > 0.28 else { break }
            let p = (k - 0.28) / 0.72
            let sx = ax + aw * 0.22, sy = botA - thA * 0.99
            let fx = sx + (w - sx) * p
            let fy = sy - h * 0.20 * p + p * p * h * 0.12
            ctx.saveGState()
            ctx.setFillColor(UIColor(red: 1, green: 0.984, blue: 0.941,
                                     alpha: 1 - p * 0.65).cgColor)
            ctx.move(to: CGPoint(x: fx, y: fy))
            ctx.addLine(to: CGPoint(x: fx - 14, y: fy - 5))
            ctx.addLine(to: CGPoint(x: fx - 9, y: fy + 4))
            ctx.closePath()
            ctx.fillPath()
            ctx.restoreGState()

        case 92, 85, 56:   // 流星
            for i in 0..<2 {
                let k = phase(t, period: 3.4, offset: CGFloat(i) * 0.5)
                ctx.saveGState()
                ctx.setStrokeColor(UIColor(red: 1, green: 0.953, blue: 0.824,
                                           alpha: 0.85 * (1 - k)).cgColor)
                ctx.setLineWidth(2)
                ctx.setLineCap(.round)
                let sx = w * 0.5 + (k - 0.5) * w * 0.55
                let sy = h * 0.14 + k * h * 0.16
                ctx.move(to: CGPoint(x: sx, y: sy))
                ctx.addLine(to: CGPoint(x: sx - 26, y: sy + 12))
                ctx.strokePath()
                ctx.restoreGState()
            }

        case 94, 95, 88:   // 红绳
            ctx.saveGState()
            ctx.setStrokeColor(UIColor(red: 0.86, green: 0.24, blue: 0.22, alpha: 0.9).cgColor)
            ctx.setLineWidth(2.2)
            ctx.setLineCap(.round)
            let yA = botA - thA * 0.52
            let yB = botB - thB * 0.52
            let p0 = CGPoint(x: ax + aw * 0.30, y: yA)
            let p2 = CGPoint(x: bx - bw * 0.30, y: yB)
            let mid = CGPoint(x: (p0.x + p2.x) / 2, y: (p0.y + p2.y) / 2 + sin(t / 1.4) * 4)
            ctx.move(to: p0)
            ctx.addQuadCurve(to: p2, control: mid)
            ctx.strokePath()
            ctx.restoreGState()

        case 103, 8, 9, 61, 66:   // 雪
            ctx.saveGState()
            for i in 0..<26 {
                let seed = CGFloat(i) * 0.618
                let x = ((seed + sin(t / 3 + seed * 6) * 0.02).truncatingRemainder(dividingBy: 1)) * w
                let y = ((seed * 1.37 + t / (14 + CGFloat(i % 5) * 3))
                    .truncatingRemainder(dividingBy: 1)) * h
                let r = 1.2 + CGFloat(i % 3) * 0.7
                ctx.setFillColor(UIColor(white: 1, alpha: 0.55).cgColor)
                ctx.fillEllipse(in: CGRect(x: x, y: y, width: r * 2, height: r * 2))
            }
            ctx.restoreGState()

        case 80, 90, 39:   // 小烟花
            let k = phase(t, period: 2.6)
            let cxp = (ax + bx) / 2
            let cyp = min(botA, botB) - min(thA, thB) * 0.86
            ctx.saveGState()
            ctx.setLineWidth(1.8)
            ctx.setLineCap(.round)
            for i in 0..<10 {
                let a = CGFloat(i) / 10 * .pi * 2 + t * 0.2
                let r = 12 + k * 46
                ctx.setStrokeColor(UIColor(red: 1, green: 0.86, blue: 0.55,
                                           alpha: 0.8 * (1 - k)).cgColor)
                ctx.move(to: CGPoint(x: cxp + cos(a) * r * 0.4, y: cyp + sin(a) * r * 0.4))
                ctx.addLine(to: CGPoint(x: cxp + cos(a) * r, y: cyp + sin(a) * r))
                ctx.strokePath()
            }
            ctx.restoreGState()

        case 67:   // 泡泡
            ctx.saveGState()
            for i in 0..<7 {
                let k = phase(t, period: 4.5, offset: CGFloat(i) * 0.14)
                let x = (ax + bx) / 2 + sin(CGFloat(i) * 2.1 + t) * w * 0.16
                let y = botA - thA * 0.66 - k * h * 0.30
                let r = 5 + CGFloat(i % 3) * 3
                ctx.setStrokeColor(UIColor(white: 1, alpha: 0.55 * (1 - k)).cgColor)
                ctx.setLineWidth(1.2)
                ctx.strokeEllipse(in: CGRect(x: x, y: y, width: r * 2, height: r * 2))
            }
            ctx.restoreGState()

        case 93, 64, 50, 46:   // 跑（速度线）
            ctx.saveGState()
            ctx.setLineCap(.round)
            for i in 0..<6 {
                let k = phase(t, period: 0.9, offset: CGFloat(i) * 0.16)
                let y = botA - thA * (0.18 + CGFloat(i % 3) * 0.22)
                ctx.setStrokeColor(UIColor(white: 1, alpha: 0.34 * (1 - k)).cgColor)
                ctx.setLineWidth(2)
                ctx.move(to: CGPoint(x: w * (0.05 + k * 0.1), y: y))
                ctx.addLine(to: CGPoint(x: w * (0.20 + k * 0.1), y: y))
                ctx.strokePath()
            }
            ctx.restoreGState()

        default:
            break
        }
    }

    private func phase(_ t: CGFloat, period: CGFloat, offset: CGFloat = 0) -> CGFloat {
        let v = (t / period + offset).truncatingRemainder(dividingBy: 1)
        return v < 0 ? v + 1 : v
    }

    // MARK: - 心

    private func drawHeart(_ ctx: CGContext, t: CGFloat, w: CGFloat, h: CGFloat,
                           cx: CGFloat, cy: CGFloat) {
        let k = phase(t, period: 3.2)
        let alpha = 0.55 * (1 - abs(k - 0.4) / 0.6)
        guard alpha > 0.02 else { return }
        let size = 9 + 3 * sin(k * .pi)

        ctx.saveGState()
        ctx.setFillColor(UIColor(red: 1, green: 0.53, blue: 0.55, alpha: alpha).cgColor)
        ctx.translateBy(x: cx, y: cy)
        ctx.scaleBy(x: size / 10, y: size / 10)
        ctx.move(to: CGPoint(x: 0, y: 6))
        ctx.addCurve(to: CGPoint(x: -10, y: -3), control1: CGPoint(x: -6, y: 4),
                     control2: CGPoint(x: -10, y: 1))
        ctx.addCurve(to: CGPoint(x: 0, y: -6), control1: CGPoint(x: -10, y: -9),
                     control2: CGPoint(x: -3, y: -9))
        ctx.addCurve(to: CGPoint(x: 10, y: -3), control1: CGPoint(x: 3, y: -9),
                     control2: CGPoint(x: 10, y: -9))
        ctx.addCurve(to: CGPoint(x: 0, y: 6), control1: CGPoint(x: 10, y: 1),
                     control2: CGPoint(x: 6, y: 4))
        ctx.closePath()
        ctx.fillPath()
        ctx.restoreGState()
    }
}
