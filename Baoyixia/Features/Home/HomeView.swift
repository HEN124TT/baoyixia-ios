//
//  HomeView.swift
//  抱一下 · iOS
//
//  首页：你自己 + 你的宠物，一颗「抱一下」。
//  不放说明文字，不放计数器，不做教程页——第一眼就该知道点哪里。
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var app: AppState
    @State private var showSettings = false
    @State private var showMe = false
    @State private var bubbleOn = true

    var body: some View {
        VStack(spacing: 0) {
            topBar

            Spacer(minLength: 0)

            hero

            Spacer(minLength: 0)

            actions
        }
        .background(Theme.pageBackground.ignoresSafeArea())
        .sheet(isPresented: $showMe) {
            MeView()
                .environmentObject(app)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(app)
        }
        .onAppear {
            AudioPlayer.shared.startBGMMenu()
            bubbleOn = true
        }
    }

    // MARK: - 顶部

    private var topBar: some View {
        HStack {
            Text("抱一下")
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .foregroundStyle(.primary)

            Spacer()

            Button {
                showMe = true
                Haptics.tap()
            } label: {
                Text("我的")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("我的")
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
    }

    // MARK: - 自己

    private var hero: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let charH = min(h * 0.74, 360)

            ZStack(alignment: .bottom) {
                // 站立的人
                if let img = app.mySkin.image {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(height: charH)
                        .shadow(color: .black.opacity(0.10), radius: 14, y: 8)
                        .accessibilityLabel("你的角色：\(app.mySkin.name)")
                }

                // 宠物 + 邀请气泡
                if app.myPet != Pet.none, let pimg = app.myPet.image {
                    HStack(alignment: .bottom, spacing: 2) {
                        VStack(alignment: .leading, spacing: 6) {
                            if bubbleOn {
                                Text("带上我，我也想抱抱")
                                    .font(.footnote.weight(.medium))
                                    .foregroundStyle(Color(red: 0.541, green: 0.294, blue: 0.180))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(
                                        Capsule()
                                            .fill(Color(red: 1.0, green: 0.933, blue: 0.855))
                                            .overlay(Capsule().strokeBorder(Color(red: 0.878, green: 0.659, blue: 0.478), lineWidth: 1))
                                    )
                                    .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
                                    .transition(.opacity)
                            }

                            Image(uiImage: pimg)
                                .resizable()
                                .scaledToFit()
                                .frame(height: charH * 0.26)
                                .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                                .accessibilityLabel("你的宠物：\(app.myPet.name)")
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.trailing, 12)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - 动作

    private var actions: some View {
        VStack(spacing: 12) {
            Button {
                Haptics.tap()
                app.stage = .prepare
            } label: {
                Text("抱一下")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 54)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 16))
            .tint(Theme.accent)
            .accessibilityHint("随机遇到一个人，一起待在一幕里")

            Button {
                Haptics.tap()
                app.startCoop()
            } label: {
                Text("一起玩")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Theme.hairline, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityHint("两个人一把伞，走一段就散")
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 14)
    }
}
