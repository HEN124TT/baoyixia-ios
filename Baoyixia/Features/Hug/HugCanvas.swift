//
//  HugCanvas.swift
//  抱一下 · iOS
//
//  CanvasView 的 SwiftUI 包装。用 UIViewRepresentable 而不是 Canvas，
//  因为 CADisplayLink + CoreGraphics 的绘制方式移植自安卓，像素级更可控。
//

import SwiftUI

struct HugCanvas: UIViewRepresentable {
    let scene: Int
    let me: UIImage?
    let partner: UIImage?
    let meSit: UIImage?
    let partnerSit: UIImage?
    var mePet: UIImage? = nil
    var partnerPet: UIImage? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeUIView(context: Context) -> CanvasView {
        let v = CanvasView()
        v.isUserInteractionEnabled = false
        return v
    }

    func updateUIView(_ v: CanvasView, context: Context) {
        v.meImage = me
        v.partnerImage = partner
        v.meSit = meSit
        v.partnerSit = partnerSit
        v.mePetImage = mePet
        v.partnerPetImage = partnerPet
        v.animated = !reduceMotion
        if v.scene != scene { v.scene = scene }
        v.setNeedsDisplay()
    }
}
