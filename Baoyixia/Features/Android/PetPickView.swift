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

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(PetLexicon.petIDs, id: \.self) { id in
                            card(id)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                Spacer(minLength: 0)

                BX.PrimaryButton(title: app.profile.pet == "none" ? "先不带，去抱一下" : "就它了，去抱一下") {
                    app.confirmPet()
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 22)
            }
        }
    }

    private func card(_ id: String) -> some View {
        let selected = app.profile.pet == id
        return Button {
            app.selectPet(id: id)
        } label: {
            VStack(spacing: 0) {
                Group {
                    if id == "none" {
                        Text("不带")
                            .font(.system(size: 14))
                            .foregroundColor(BX.faint)
                            .frame(width: 84, height: 84)
                            .background(Circle().fill(BX.c(0xF0E8E2)))
                    } else if let img = UIImage(named: id) {
                        Image(uiImage: img).resizable().scaledToFit()
                            .frame(width: 84, height: 84)
                    } else {
                        ProgramPet(id: id).frame(width: 84, height: 84)
                    }
                }
            }
            .padding(.horizontal, 6)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .frame(width: 96)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(selected ? BX.c(0xFFF1E9) : BX.c(0xFFFFFF, 0.70))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(selected ? BX.coral : BX.border.opacity(0.47),
                                          lineWidth: selected ? 1.8 : 1)
                    )
            )
            .scaleEffect(selected ? 1.03 : 1)
        }
        .buttonStyle(.plain)
    }
}
