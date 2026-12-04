//
//  Theme.swift
//  抱一下 · iOS
//
//  全站配色与基础视觉元素。画布以外的界面全部走系统语义色，跟随深浅色；
//  只有「拥抱页」的画布才用场景自己的暖色（因为那是一张画）。
//

import SwiftUI

enum Theme {
    /// 品牌主色（取自图标橙色）
    static let accent = Color(red: 0.98, green: 0.45, blue: 0.15)
    static let accentSoft = Color(red: 0.99, green: 0.72, blue: 0.49)

    /// 页面底色：浅色偏米，深色偏墨
    static let pageBackground = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.07, green: 0.07, blue: 0.08, alpha: 1)
            : UIColor(red: 0.99, green: 0.98, blue: 0.96, alpha: 1)
    })

    /// 卡片底色
    static let card = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.13, green: 0.13, blue: 0.14, alpha: 1)
            : UIColor.white
    })

    static let hairline = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 1, alpha: 0.10)
            : UIColor(white: 0, alpha: 0.07)
    })

    /// 次要文字
    static let subText = Color.secondary

    /// 全局统一的圆角
    static let radius: CGFloat = 18
}

/// ∞ 标记：用两段圆弧拼出，和图标同形
struct InfinityMark: View {
    var lineWidth: CGFloat = 11
    var tint: Color = Theme.accent

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let r = min(h * 0.46, w * 0.235)

            ZStack {
                Circle()
                    .strokeBorder(
                        AngularGradient(
                            colors: [tint, Theme.accentSoft, tint],
                            center: .center
                        ),
                        lineWidth: lineWidth
                    )
                    .frame(width: r * 2, height: r * 2)
                    .position(x: w * 0.265, y: h / 2)

                Circle()
                    .strokeBorder(
                        AngularGradient(
                            colors: [Theme.accentSoft, tint, Theme.accentSoft],
                            center: .center
                        ),
                        lineWidth: lineWidth
                    )
                    .frame(width: r * 2, height: r * 2)
                    .position(x: w * 0.735, y: h / 2)
            }
            .compositingGroup()
        }
        .accessibilityHidden(true)
    }
}

/// 通用的大圆角卡片背景
struct CardBackground: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                    .fill(Theme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                            .strokeBorder(Theme.hairline, lineWidth: 1)
                    )
            )
    }
}

extension View {
    func cardStyle(padding: CGFloat = 16) -> some View {
        modifier(CardBackground(padding: padding))
    }
}
