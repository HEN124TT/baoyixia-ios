//
//  BaoyixiaApp.swift
//  抱一下 · iOS
//
//  App 入口。状态由 AppState 统一持有，首屏根据登录态决定进 SignInView 还是 PickView。
//

import SwiftUI

@main
struct BaoyixiaApp: App {
    @StateObject private var app = AppState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .tint(Theme.accent)
                .preferredColorScheme(nil)          // 跟随系统深浅色
                .onChange(of: scenePhase) { _, phase in
                    if phase != .active { AudioPlayer.shared.duck(false) }
                    else { AudioPlayer.shared.duck(true) }
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        ZStack {
            Theme.pageBackground.ignoresSafeArea()

            if app.isReady {
                if app.needsSignIn {
                    SignInView()
                        .transition(.opacity)
                } else {
                    PickView()
                        .transition(.opacity)
                }
            } else {
                SplashView()
            }
        }
        .animation(.easeInOut(duration: 0.35), value: app.isReady)
        .animation(.easeInOut(duration: 0.35), value: app.needsSignIn)
        .task { await app.bootstrap() }
    }
}

/// 启动页：暖底 + ∞ 标记（无长动画，符合 HIG「启动要快」）
struct SplashView: View {
    @State private var glow = false

    var body: some View {
        VStack(spacing: 18) {
            InfinityMark()
                .frame(width: 88, height: 56)
                .shadow(color: Theme.accent.opacity(glow ? 0.45 : 0.15), radius: glow ? 22 : 8)
            Text("抱一下")
                .font(.system(.title3, design: .rounded).weight(.medium))
                .foregroundStyle(.secondary)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { glow = true }
        }
        .accessibilityLabel("抱一下，正在启动")
    }
}
