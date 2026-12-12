//
//  PetPickView.swift
//  抱一下 · iOS
//
//  安卓 buildPetPick：「带上我，我也想抱抱」气泡 + 宠物横排 16 格（最后是「不带」）。
//

import SwiftUI

struct PetPickView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        ZStack {
            BX.PageBackground()

            VStack(spacing: 0) {
                BX.BackLink(title: "返回") { app.go(.home) }

                Spacer(minLength: 0)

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
            }
            .padding(.bottom, 40)
        }
    }

    private func card(_ id: String) -> some View {
        Button {
            Haptics.tap()
            app.selectPet(id: id)
            app.go(.home)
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
                    .fill(BX.c(0xFFFFFF, 0.70))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(app.profile.pet == id ? BX.coral : BX.border.opacity(0.47),
                                          lineWidth: app.profile.pet == id ? 1.6 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

