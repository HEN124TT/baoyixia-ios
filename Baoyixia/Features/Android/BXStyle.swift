//
//  BXStyle.swift
//  抱一下 · iOS
//
//  安卓 1.0.26 的视觉令牌：色值、字号、圆角、按钮形状全部照 MainActivity.java 抄，
//  一个数字都不自己发明。所有新页面只允许从这里取样式。
//

import SwiftUI
import UIKit

enum BX {

    // MARK: - 色值（对应安卓 0xAARRGGBB）

    static func c(_ hex: UInt32, _ alpha: Double = 1) -> Color {
        Color(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }

    static let gradientTop = c(0xFEFAF5)
    static let gradientMid = c(0xF4E7DE)
    static let gradientBottom = c(0xEFDCD4)

    static let ink = c(0x4A3F3A)
    static let body = c(0x3A2F2B)
    static let sub = c(0x9C8A80)
    static let soft = c(0x8C7C74)
    static let faint = c(0xB3A29A)
    static let ink2 = c(0x6B5B54)

    static let coral = c(0xE8897A)
    static let coralDeep = c(0xE8785E)
    static let accentInk = c(0xC97C6B)
    static let warmDeep = c(0x8A4B2E)

    static let border = c(0xE8BEB0)
    static let cardFill = c(0xFFFFFF, 0.97)
    static let cardStroke = c(0xE8BEB0, 0.20)
    static let ghostFill = c(0xFFFFFF, 0.90)
    static let ghostStroke = c(0xE8BEB0, 0.33)

    static let barFull = c(0xE0A87A)
    static let barMood = c(0xE8897A)
    static let barEnergy = c(0x8BB8A8)
    static let barPoints = c(0xB88BB8)

    // MARK: - 底

    struct PageBackground: View {
        var body: some View {
            LinearGradient(
                colors: [BX.gradientTop, BX.gradientMid, BX.gradientBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
    }

    // MARK: - 文字

    static func label(_ s: String) -> some View {
        Text(s)
            .font(.system(size: 12))
            .foregroundColor(BX.faint)
            .kerning(0.6)
            .padding(.top, 12)
            .padding(.bottom, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 按钮

    struct PrimaryButton: View {
        let title: String
        var enabled: Bool = true
        let action: () -> Void

        var body: some View {
            Button {
                if enabled {
                    Haptics.tap()
                    action()
                }
            } label: {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(BX.coral))
                    .opacity(enabled ? 1 : 0.5)
            }
            .buttonStyle(.plain)
            .disabled(!enabled)
        }
    }

    struct GhostButton: View {
        let title: String
        var enabled: Bool = true
        var action: () -> Void

        var body: some View {
            Button {
                if enabled {
                    Haptics.tap()
                    action()
                }
            } label: {
                Text(title)
                    .font(.system(size: 15))
                    .foregroundColor(BX.soft)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        Capsule()
                            .fill(BX.ghostFill)
                            .overlay(Capsule().strokeBorder(BX.ghostStroke, lineWidth: 1))
                    )
                    .opacity(enabled ? 1 : 0.45)
            }
            .buttonStyle(.plain)
            .disabled(!enabled)
        }
    }

    /// 输入框（安卓 et()）：白底、圆角 12、内边距 12
    struct Field: View {
        let placeholder: String
        @Binding var text: String
        var keyboard: UIKeyboardType = .default
        var limit: Int? = nil

        var body: some View {
            TextField("", text: $text, prompt: Text(placeholder).foregroundColor(BX.faint))
                .keyboardType(keyboard)
                .font(.system(size: 15))
                .foregroundColor(BX.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(BX.c(0xFFFFFF, 0.92))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(BX.ghostStroke, lineWidth: 1)
                        )
                )
                .onChange(of: text) { _, v in
                    if let limit, v.count > limit { text = String(v.prefix(limit)) }
                }
        }
    }

    // MARK: - 卡片

    struct Card<Content: View>: View {
        var padding: CGFloat = 16
        var radius: CGFloat = 18
        @ViewBuilder var content: Content

        var body: some View {
            content
                .padding(padding)
                .background(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(BX.cardFill)
                        .overlay(
                            RoundedRectangle(cornerRadius: radius, style: .continuous)
                                .strokeBorder(BX.cardStroke, lineWidth: 1)
                        )
                )
        }
    }

    /// 顶部返回（安卓「‹ 账号」「‹ 宠物家」）
    struct BackLink: View {
        let title: String
        let action: () -> Void

        var body: some View {
            Button {
                Haptics.tap()
                action()
            } label: {
                Text("‹ " + title)
                    .font(.system(size: 15))
                    .foregroundColor(BX.soft)
                    .padding(.trailing, 16)
                    .padding(.bottom, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    /// 一句话提示（安卓 toast）
    struct Toast: ViewModifier {
        @Binding var text: String?

        func body(content: Content) -> some View {
            content.overlay(alignment: .bottom) {
                if let t = text {
                    Text(t)
                        .font(.system(size: 13))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.black.opacity(0.72)))
                        .padding(.bottom, 40)
                        .transition(.opacity)
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                                text = nil
                            }
                        }
                }
            }
        }
    }
}

extension View {
    func bxToast(_ text: Binding<String?>) -> some View { modifier(BX.Toast(text: text)) }
}


