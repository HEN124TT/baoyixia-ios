//
//  BackGesture.swift
//  抱一下 · iOS
//
//  返回对齐安卓系统返回：左上角返回键 + 屏幕左边缘向右滑动返回。
//  用 SwiftUI DragGesture 判定边缘手势（起点在左侧 28pt 内、横向右滑超过 44pt），
//  不拦截点按和页面滚动。
//

import SwiftUI

extension View {
    /// 左边缘右滑返回；与页面内点按、滚动同时识别。
    func edgeBack(_ action: @MainActor @escaping () -> Void) -> some View {
        simultaneousGesture(
            DragGesture(minimumDistance: 12)
                .onEnded { value in
                    guard value.startLocation.x < 28,
                          value.translation.width > 44,
                          abs(value.translation.height) < 28 else { return }
                    action()
                }
        )
    }
}
