//
//  HomeView.swift
//  抱一下 · iOS
//
//  安卓 1.0.26 首页：右上「我的」胶囊 / 人物占屏高 38% / 204dp 圆按钮（LOGO 118 + 「抱一下」）
//  右下角宠物 + 头顶名签 + 说话气泡 / 底部「退出登录」。没有「一起玩」。
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var app: AppState

    @State private var petBubble: String?
    @State private var intro = false
    @State private var showQuit = false

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let charH = h * 0.38

            ZStack(alignment: .top) {
                BX.PageBackground()

                // 我的
                HStack {
                    Spacer()
                    Button {
                        Haptics.tap()
                        app.go(.account)
                    } label: {
                        Text("我的")
                            .font(.system(size: 13))
                            .foregroundColor(BX.soft)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(BX.c(0xFFFFFF, 0.90))
                                    .overlay(Capsule().strokeBorder(BX.ghostStroke, lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 10)
                    .padding(.trailing, 10)
                }

                // 人物
                VStack(spacing: 0) {
                    if let img = UIImage(named: app.profile.skin) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(height: charH)
                            .shadow(color: .black.opacity(0.10), radius: 12, y: 6)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.top, 24)
                .frame(maxWidth: .infinity)

                // 抱一下 圆按钮
                Button {
                    Haptics.tap()
                    app.playIntro { app.beginHug() }
                    intro = true
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [BX.c(0xFFFDF9), BX.c(0xFFE4CE)],
                                    center: .center,
                                    startRadius: 8,
                                    endRadius: 130
                                )
                            )
                            .overlay(Circle().strokeBorder(BX.c(0xE8BEB0, 0.19), lineWidth: 1))
                            .shadow(color: .black.opacity(0.12), radius: 7, y: 4)

                        VStack(spacing: 0) {
                            Image("Logo")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 118, height: 118)
                                .padding(.top, 16)

                            Spacer(minLength: 0)

                            Text("抱一下")
                                .font(.system(size: 21, weight: .bold))
                                .kerning(2.5)
                                .foregroundColor(BX.coralDeep)
                                .padding(.bottom, 18)
                        }
                    }
                    .frame(width: 204, height: 204)
                }
                .buttonStyle(.plain)
                .position(x: geo.size.width / 2, y: 24 + charH + 16 + 102)

                // 宠物角
                VStack(alignment: .trailing, spacing: 4) {
                    if let b = petBubble {
                        Text(b)
                            .font(.system(size: 12))
                            .foregroundColor(BX.ink2)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(BX.c(0xFFFFFF, 0.95))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(BX.ghostStroke, lineWidth: 1)
                                    )
                            )
                            .frame(maxWidth: 230, alignment: .trailing)
                            .fixedSize(horizontal: false, vertical: true)
                            .transition(.opacity)
                    }

                    if app.profile.hasPet {
                        Text(app.profile.petDisplayName)
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundColor(BX.ink)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(
                                Capsule()
                                    .fill(BX.c(0xFFFFFF, 0.95))
                                    .overlay(Capsule().strokeBorder(BX.ghostStroke, lineWidth: 1))
                            )
                            .padding(.trailing, 10)
                    }

                    if app.profile.hasPet, let pimg = UIImage(named: app.profile.pet) {
                        Button {
                            Haptics.tap()
                            let lines = PetLexicon.lines(for: app.profile.pet)
                            petBubble = lines.randomElement()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
                                withAnimation { petBubble = nil }
                            }
                        } label: {
                            Image(uiImage: pimg)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 76, height: 76)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button {
                            Haptics.tap()
                            app.go(.petPick)
                        } label: {
                            Text("挑宠物")
                                .font(.system(size: 11))
                                .foregroundColor(BX.soft)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(BX.c(0xFFFFFF, 0.9))
                                        .overlay(Capsule().strokeBorder(BX.ghostStroke, lineWidth: 1))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.trailing, 16)
                .padding(.bottom, 28)

                // 退出登录
                VStack {
                    Spacer()
                    Button {
                        showQuit = true
                    } label: {
                        Text("退出登录")
                            .font(.system(size: 11))
                            .foregroundColor(BX.c(0xC4B4AC))
                            .padding(.bottom, 20)
                    }
                    .buttonStyle(.plain)
                }
            }
            .overlay {
                if intro {
                    IntroFlash { intro = false }
                }
            }
            .confirmationDialog("退出后需要重新登录，确定退出？", isPresented: $showQuit, titleVisibility: .visible) {
                Button("退出", role: .destructive) { app.signOut() }
                Button("算了", role: .cancel) { }
            }
        }
        .onAppear {
            AudioPlayer.shared.startBGMMenu()
            app.refreshProfile()
        }
    }
}

/// 点圆按钮时的一下白闪（安卓 LogoIntroView 的同款手感，不拖时间）
private struct IntroFlash: View {
    let done: () -> Void
    @State private var on = false

    var body: some View {
        ZStack {
            BX.c(0xFFF7F1).opacity(on ? 0.0 : 0.85)
            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(width: 120, height: 120)
                .opacity(on ? 0 : 1)
                .scaleEffect(on ? 1.25 : 1)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 0.55)) { on = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { done() }
        }
    }
}

