//
//  AfterView.swift
//  抱一下 · iOS
//
//  安卓 buildAfter：「抱完了」/「各走各的」/ 一句话 /「再抱一次」/「先走了」。
//

import SwiftUI

struct AfterView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        ZStack {
            BX.PageBackground()

            VStack(spacing: 0) {
                Spacer(minLength: 0)

                Text("抱完了")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(BX.ink)

                Text("各走各的")
                    .font(.system(size: 14.5))
                    .foregroundColor(BX.soft)
                    .padding(.top, 12)
                    .padding(.bottom, 8)

                Text(app.myWord.isEmpty ? "这一下抱着，就够了。" : app.myWord)
                    .font(.system(size: 12))
                    .foregroundColor(BX.faint)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .padding(.bottom, 40)

                BX.PrimaryButton(title: "再抱一次") {
                    app.beginHug()
                }
                .frame(width: 214)

                BX.GhostButton(title: "先走了") {
                    app.go(.home)
                }
                .frame(width: 214)
                .padding(.top, 11)

                Spacer(minLength: 0)
            }
            .padding(.bottom, 40)
        }
        .onAppear { AudioPlayer.shared.startBGMMenu() }
    }
}
