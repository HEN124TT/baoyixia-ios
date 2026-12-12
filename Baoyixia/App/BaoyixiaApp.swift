//
//  BaoyixiaApp.swift
//  抱一下 · iOS
//
//  App 入口。首屏顺序：协议 → 登录/游客 → 首页 → 选角色/宠物 → 拥抱 / 一起玩。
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
                if !app.agreed {
                    AgreementView()
                        .transition(.opacity)
                } else if app.needsSignIn {
                    SignInView()
                        .transition(.opacity)
                } else {
                    stageView
                        .transition(.opacity)
                }
            } else {
                SplashView()
            }
        }
        .animation(.easeInOut(duration: 0.35), value: app.isReady)
        .animation(.easeInOut(duration: 0.35), value: app.needsSignIn)
        .animation(.easeInOut(duration: 0.35), value: app.agreed)
        .animation(.easeInOut(duration: 0.30), value: app.stage)
        .task { await app.bootstrap() }
    }

    @ViewBuilder
    private var stageView: some View {
        switch app.stage {
        case .home:
            HomeView()
        case .prepare:
            PrepareView()
        case .guess:
            GuessView()
        case .coop:
            CoopScreen()
        case .words:
            WordsView()
        case .hug:
            HugScreen()
        }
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
