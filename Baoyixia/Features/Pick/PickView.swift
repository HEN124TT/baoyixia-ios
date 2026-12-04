//
//  PickView.swift
//  抱一下 · iOS
//
//  选人页：两行横滑（上排女生 / 下排男生），底部一颗「抱一下」。
//  交互全部走系统惯用手势：横向 ScrollView 滑动 + 点按选中 + 长按预览。
//

import SwiftUI

struct PickView: View {
    @EnvironmentObject private var app: AppState
    @State private var showHug = false
    @State private var showAbout = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Spacer(minLength: 6)
            rows
            Spacer(minLength: 6)
            startButton
        }
        .background(Theme.pageBackground.ignoresSafeArea())
        .fullScreenCover(isPresented: $showHug) {
            HugScreen()
                .environmentObject(app)
        }
        .sheet(isPresented: $showAbout) {
            AboutSheet()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            AudioPlayer.shared.startBGMMenu()
        }
    }

    // MARK: - 顶部

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("抱一下")
                    .font(.system(.largeTitle, design: .rounded).weight(.semibold))
                Text(app.isGuest ? "游客 · 配对只在本机" : "已用 Apple 账号登录")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Menu {
                Button("关于抱一下") { showAbout = true }
                Button(app.isGuest ? "用 Apple 登录" : "退出登录", role: app.isGuest ? nil : .destructive) {
                    if app.isGuest {
                        app.needsSignIn = true
                    } else {
                        app.signOut()
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 22, weight: .regular))
                    .frame(width: 44, height: 44)      // 44pt 触控区
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("更多")
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // MARK: - 两行选人

    private var rows: some View {
        VStack(spacing: 14) {
            SkinRow(title: "她", skins: app.topRow, selected: app.mySkin, onSelect: app.select)
            SkinRow(title: "他", skins: app.bottomRow, selected: app.mySkin, onSelect: app.select)
        }
    }

    // MARK: - 开始

    private var startButton: some View {
        VStack(spacing: 10) {
            Button {
                app.beginHug()
                Haptics.tap()
                showHug = true
            } label: {
                Text("抱一下")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 54)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 16))
            .tint(Theme.accent)
            .accessibilityHint("随机匹配一个陌生人，一起进入一个场景")

            Text("配到谁、去什么地方，都是随机的")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }
}

// MARK: - 一行角色卡

private struct SkinRow: View {
    let title: String
    let skins: [Skin]
    let selected: Skin
    let onSelect: (Skin) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 22)
                .accessibilityHidden(true)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(skins) { skin in
                        SkinCard(skin: skin, isSelected: skin.id == selected.id) {
                            onSelect(skin)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 4)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

private struct SkinCard: View {
    let skin: Skin
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isSelected ? Theme.accent.opacity(0.10) : Theme.card)

                if let img = skin.image {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .padding(.top, 6)
                        .padding(.horizontal, 4)
                        .frame(height: 116)
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.quaternary)
                        .frame(height: 116)
                }

                Text(skin.name)
                    .font(.caption2)
                    .foregroundStyle(isSelected ? Theme.accent : .secondary)
                    .padding(.bottom, 5)
                    .lineLimit(1)
            }
            .frame(width: 92, height: 132)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? Theme.accent : Theme.hairline,
                                  lineWidth: isSelected ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(skin.name)
        .accessibilityAddTraits(.isButton)
        .accessibilityAddTraits(isSelected ? AccessibilityTraits.isSelected : AccessibilityTraits())
    }
}

// MARK: - 关于

private struct AboutSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        InfinityMark().frame(width: 54, height: 34)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("抱一下").font(.headline)
                            Text("版本 1.0.0").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }

                    Text("和陌生人抱一下，然后各走各的。没有聊天记录，不露脸，不填资料。免费，没有内购，没有广告。")
                        .font(.body)

                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        Label("所有画面都是程序实时绘制的插画", systemImage: "paintbrush.pointed")
                        Label("不做用户画像，不做个性化推荐", systemImage: "hand.raised.slash")
                        Label("不收集通讯录、定位、照片", systemImage: "lock.shield")
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                    Text("人马座（温岭石塘人马座软件工作室）")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                }
                .padding(20)
            }
            .background(Theme.pageBackground)
            .navigationTitle("关于")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
