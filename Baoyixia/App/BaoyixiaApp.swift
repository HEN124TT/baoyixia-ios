//
//  BaoyixiaApp.swift
//  抱一下 · iOS
//
//  App 入口。屏幕顺序与安卓 1.0.26 完全一致，全部由 AppState.stage 驱动。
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
                .preferredColorScheme(nil)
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
            BX.PageBackground()

            if app.isReady {
                stageView
                    .transition(.opacity)
            } else {
                SplashView()
            }
        }
        .animation(.easeInOut(duration: 0.30), value: app.stage)
        .animation(.easeInOut(duration: 0.35), value: app.isReady)
        .task { await app.bootstrap() }
    }

    @ViewBuilder
    private var stageView: some View {
        switch app.stage {
        case .agree:
            AgreementView()
        case .entry:
            EntryView()
        case .register:
            RegisterView()
        case .login:
            LoginView()
        case .home:
            HomeView()
        case .wait:
            WaitView()
        case .guess:
            GuessView()
        case .coop:
            CoopScreen()
        case .words:
            WordsView()
        case .hug:
            HugScreen()
        case .after:
            AfterView()
        case .account:
            AccountView()
        case .petHome:
            PetHomeView()
        case .petPick:
            PetPickView()
        case .checkin:
            CheckinView()
        case .shop:
            ShopView()
        case .prepare:
            HomeView()
        }
    }
}

/// 启动页：暖底 + ∞ 标记（无长动画，符合 HIG「启动要快」）
struct SplashView: View {
    @State private var glow = false

    var body: some View {
        VStack(spacing: 18) {
            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(width: 96, height: 96)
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

