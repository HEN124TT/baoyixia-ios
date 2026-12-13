//
//  PetPickView.swift
//  抱一下 · iOS
//
//  登录后的第二步：选宠物。
//  安卓 buildPetPick 的 16 格（最后一格是「不带」），选好按「就它了」才进首页。
//  从「我的 → 换一只宠物」进来时，选完回「我的」。
//

import SwiftUI

struct PetPickView: View {
    @EnvironmentObject private var app: AppState

    /// 只有用户自己点过才有值；第一次进来一格都不高亮
    @State private var chosen: String? = nil

    private var current: String? {
        chosen ?? (app.petPickReturn == .account ? app.profile.pet : nil)
    }

    var body: some View {
        ZStack {
            BX.PageBackground()

            VStack(spacing: 0) {
                HStack {
                    BX.BackLink(title: app.petPickReturn == .account ? "我的" : "返回") {
                        app.goBack()
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)

                Text("选一只宠物")
                    .font(.system(size: 26, weight: .bold))
                    .kerning(2)
                    .foregroundColor(BX.ink)

                Text(app.petPickReturn == .account
                     ? "换好之后，首页右下角就是它"
                     : "第二步 · 挑一个陪你抱抱的")
                    .font(.system(size: 12.5))
                    .foregroundColor(BX.sub)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                Text("带上我，我也想抱抱")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(BX.warmDeep)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(BX.c(0xFFEEDA))
                            .overlay(Capsule().strokeBorder(BX.c(0xE0A87A), lineWidth: 1))
                    )
                    .padding(.bottom, 16)

                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                                        GridItem(.flexible(), spacing: 10),
                                        GridItem(.flexible(), spacing: 10),
                                        GridItem(.flexible(), spacing: 10)],
                              spacing: 10) {
                        ForEach(PetLexicon.petIDs, id: \.self) { id in
                            card(id)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 6)
                }

                let needPick = current == nil
                BX.PrimaryButton(title: needPick ? "先在上面挑一只" : "就它了，去抱一下",
                                 enabled: !needPick) {
                    guard current != nil else { return }
                    app.confirmPet()
                }
                .padding(.horizontal, 22)
                .padding(.top, 10)
                .padding(.bottom, 22)
            }
        }
    }

    private func card(_ id: String) -> some View {
        let selected = current == id
        return Button {
            app.selectPet(id: id)
            chosen = id
            Haptics.tap()
        } label: {
            VStack(spacing: 0) {
                Group {
                    if id == "none" {
                        Text("不带")
                            .font(.system(size: 13))
                            .foregroundColor(BX.faint)
                            .frame(width: 62, height: 62)
                            .background(Circle().fill(BX.c(0xF0E8E2)))
                    } else if let img = UIImage(named: id) {
                        Image(uiImage: img).resizable().scaledToFit()
                            .frame(width: 66, height: 66)
                    } else {
                        ProgramPet(id: id).frame(width: 66, height: 66)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(selected ? BX.c(0xFFF1E9) : BX.c(0xFFFFFF, 0.70))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(selected ? BX.coral : BX.border.opacity(0.47),
                                          lineWidth: selected ? 1.8 : 1)
                    )
            )
            .scaleEffect(selected ? 1.03 : 1)
        }
        .buttonStyle(.plain)
    }
}
