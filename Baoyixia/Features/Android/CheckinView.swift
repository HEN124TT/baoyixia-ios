//
//  CheckinView.swift
//  抱一下 · iOS
//
//  安卓 buildSignIn：每日签到 / 「一天只能领一次；漏签一天，新一轮从第 1 天开始」/
//  7 天格（第N天 · 宠粮×N · 已领 / 今日 / 未开始）/「签到领宠粮×N」。
//

import SwiftUI

struct CheckinView: View {
    @EnvironmentObject private var app: AppState
    @State private var toast: String?

    var body: some View {
        ZStack {
            BX.PageBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    BX.BackLink(title: "宠物家") { app.go(.petHome) }

                    Text("每日签到")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(BX.ink)

                    Text("一天只能领一次；漏签一天，新一轮从第 1 天开始")
                        .font(.system(size: 12.5))
                        .foregroundColor(BX.sub)
                        .multilineTextAlignment(.center)
                        .padding(.top, 8)
                        .padding(.bottom, 18)

                    HStack(spacing: 10) {
                        ForEach(1...7, id: \.self) { i in
                            dayCard(i)
                        }
                    }

                    BX.PrimaryButton(
                        title: app.profile.signedToday
                            ? "今日已签到"
                            : "签到领宠粮×\(app.profile.checkinRewards[app.profile.nextCheckinDay - 1])",
                        enabled: !app.profile.signedToday
                    ) {
                        if let r = app.profile.claimDaily() {
                            toast = r
                            app.refreshProfile()
                        }
                    }
                    .padding(.top, 22)
                }
                .padding(.horizontal, 22)
                .padding(.top, 24)
                .padding(.bottom, 30)
            }
        }
        .bxToast($toast)
        .onAppear { app.refreshProfile() }
    }

    private func dayCard(_ i: Int) -> some View {
        let claimed = (app.profile.checkinMask & (1 << (i - 1))) != 0
        let isToday = !app.profile.signedToday && i == app.profile.nextCheckinDay
        let state = claimed ? "已领" : (isToday ? "今日" : "未开始")

        return VStack(spacing: 0) {
            Text("第\(i)天")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(BX.ink)
            Text("宠粮×\(app.profile.checkinRewards[i - 1])")
                .font(.system(size: 11))
                .foregroundColor(BX.soft)
                .padding(.vertical, 6)
            Text(state)
                .font(.system(size: 11))
                .foregroundColor(isToday ? BX.coral : BX.sub)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 6)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(BX.c(0xFFFFFF, 0.97))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(BX.cardStroke, lineWidth: 1)
                )
        )
    }
}
