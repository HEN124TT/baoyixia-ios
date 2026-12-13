//
//  PickSkinView.swift
//  抱一下 · iOS
//
//  登录成功后的第一步：选人物。
//  自己选，绝不替用户默认配一个。选完「就这个」→ 选宠物 → 首页。
//  从「我的」进来时是换形象，选完回「我的」。
//

import SwiftUI

struct PickSkinView: View {
    @EnvironmentObject private var app: AppState

    /// 只有用户自己点过才有值；第一次进来一格都不高亮，绝不替用户先配一个
    @State private var chosen: String? = nil

    private var current: String? {
        chosen ?? (app.pickSkinReturn == .account ? app.profile.skin : nil)
    }

    private let columns = [GridItem(.flexible(), spacing: 10),
                           GridItem(.flexible(), spacing: 10),
                           GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ZStack {
            BX.PageBackground()

            VStack(spacing: 0) {
                HStack {
                    if app.pickSkinReturn == .account {
                        BX.BackLink(title: "我的") { app.go(.account) }
                    } else {
                        Button {
                            app.signOut()
                        } label: {
                            Text("‹ 返回登录")
                                .font(.system(size: 13))
                                .foregroundColor(BX.faint)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)

                Text("选一个你")
                    .font(.system(size: 26, weight: .bold))
                    .kerning(2)
                    .foregroundColor(BX.ink)

                Text(app.pickSkinReturn == .account
                     ? "换好之后，抱一下里就是你现在的样子"
                     : "第一步 · 挑一个待会儿出门的样子")
                    .font(.system(size: 12.5))
                    .foregroundColor(BX.sub)
                    .padding(.top, 8)
                    .padding(.bottom, 14)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        BX.label("女生")
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(PetLexicon.rowF.filter { $0 != "myst" }, id: \.self) { id in
                                card(id)
                            }
                        }

                        BX.label("男生")
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(PetLexicon.rowM.filter { $0 != "myst" }, id: \.self) { id in
                                card(id)
                            }
                        }

                        Button {
                            app.pickRandomSkin(side: app.profile.side)
                            chosen = app.profile.skin
                            Haptics.heavy()
                        } label: {
                            Text("随便帮我挑一个")
                                .font(.system(size: 12.5))
                                .foregroundColor(BX.accentInk)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 8)
                    }
                    .padding(.horizontal, 22)
                    .padding(.bottom, 12)
                }

                VStack(spacing: 8) {
                    let needPick = current == nil
                    BX.PrimaryButton(title: app.pickSkinReturn == .account
                                     ? "就换成这样"
                                     : (needPick ? "先在上面挑一个你自己" : "就这个，下一步"),
                                     enabled: !needPick) {
                        guard current != nil else { return }
                        app.confirmSkin()
                    }
                    Text(app.pickSkinReturn == .account ? "" : "第二步是挑一只宠物，然后就能抱一下了")
                        .font(.system(size: 11))
                        .foregroundColor(BX.faint)
                        .opacity(app.pickSkinReturn == .account ? 0 : 1)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 20)
            }
        }
    }

    private func card(_ id: String) -> some View {
        let selected = current == id
        return Button {
            app.pickSkin(id: id, side: id.hasPrefix("f") ? "f" : "m")
            chosen = id
            Haptics.tap()
        } label: {
            ZStack(alignment: .bottomTrailing) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(selected ? BX.c(0xFFF1E9) : BX.c(0xFFFFFF, 0.62))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(selected ? BX.coral : BX.border.opacity(0.30),
                                          lineWidth: selected ? 2 : 1)
                    )

                if let img = UIImage(named: id) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .padding(3)
                }

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundColor(BX.coral)
                        .padding(5)
                }
            }
            .frame(height: 118)
            .scaleEffect(selected ? 1.02 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(PetLexicon.skinLabel(id))
    }
}
