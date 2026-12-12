//
//  WaitView.swift
//  抱一下 · iOS
//
//  安卓 buildWait：一句「正在找人也抱一下…」+ 一个「算了」。
//  没人来就由 MatchEngine 在约 8.4 秒后静默切到本地陪抱伙伴（与安卓同一条路）。
//

import SwiftUI

struct WaitView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        ZStack {
            BX.PageBackground()

            VStack(spacing: 0) {
                Spacer(minLength: 0)

                Text(app.waitNote)
                    .font(.system(size: 12))
                    .foregroundColor(BX.faint)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                BX.GhostButton(title: "算了") {
                    app.cancelMatching()
                }
                .frame(width: 150)
                .padding(.top, 26)

                Spacer(minLength: 0)
            }
            .padding(.bottom, 60)
        }
        .onAppear { app.startMatching() }
    }
}
