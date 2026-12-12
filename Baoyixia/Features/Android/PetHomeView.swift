//
//  PetHomeView.swift
//  抱一下 · iOS
//
//  安卓 buildPetHome：名签 + 84dp 宠物（呼吸）+ 状态句 + 宠粮 + PK 战绩 +
//  饱食 / 心情 / 体力 / 积分 四条状态条 + 喂一下 / 陪它玩 / 休息一下 +
//  每日签到 / 派它 PK / 积分商店。
//

import SwiftUI

struct PetHomeView: View {
    @EnvironmentObject private var app: AppState

    @State private var bubble: String?
    @State private var breathing = false
    @State private var shaking = false
    @State private var pk: PKResult?
    @State private var toast: String?

    var body: some View {
        ZStack {
            BX.PageBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    BX.BackLink(title: "账号") { app.go(.account) }

                    if let b = bubble {
                        Text(b)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(BX.ink)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(BX.c(0xFFFFFF, 0.97))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .strokeBorder(BX.ghostStroke, lineWidth: 1)
                                    )
                            )
                            .padding(.bottom, 8)
                            .transition(.opacity)
                    }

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
                        .padding(.bottom, 4)

                    Group {
                        if let img = UIImage(named: app.profile.pet) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                        } else {
                            ProgramPet(id: app.profile.pet)
                        }
                    }
                    .frame(width: 84, height: 84)
                    .scaleEffect(breathing ? 1.02 : 1.0)
                    .offset(x: shaking ? 6 : 0)
                    .onTapGesture {
                        Haptics.tap()
                        app.profile.petPet()
                        say("它蹭了蹭你的手心，尾巴翘起来了")
                    }
                    .onAppear {
                        withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                            breathing = true
                        }
                    }

                    Text(app.profile.petStateLine())
                        .font(.system(size: 13))
                        .foregroundColor(BX.sub)
                        .padding(.top, 4)
                        .padding(.bottom, 18)

                    Text("宠粮×\(app.profile.food)")
                        .font(.system(size: 12.5))
                        .foregroundColor(BX.soft)
                        .padding(.bottom, 10)

                    Text("PK 胜 \(app.profile.petWins) 负 \(app.profile.petLosses) · 今日 PK \(app.profile.pkToday)/\(app.profile.pkCapacity)")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundColor(BX.warmDeep)
                        .padding(.bottom, 12)

                    VStack(spacing: 10) {
                        StatBar(label: "饱食", value: app.profile.petFull, color: BX.barFull)
                        StatBar(label: "心情", value: app.profile.petMood, color: BX.barMood)
                        StatBar(label: "体力", value: app.profile.petEnergy, color: BX.barEnergy)
                        StatBar(label: "积分", value: min(app.profile.points, 100),
                                color: BX.barPoints, text: "\(app.profile.points)")
                    }

                    HStack(spacing: 10) {
                        BX.GhostButton(title: "喂一下") {
                            guard app.profile.takeFood() else {
                                toast = "宠粮空了，签到或去积分商店兑换"; return
                            }
                            app.profile.petAct(full: 15, mood: 5, energy: 5)
                            say("它吧唧吧唧吃完了，肚子暖了")
                        }
                        BX.GhostButton(title: "陪它玩") {
                            app.profile.petAct(full: -5, mood: 12, energy: -8)
                            say("它蹦蹦跳跳，玩得很开心")
                        }
                        BX.GhostButton(title: "休息一下") {
                            app.profile.petAct(full: 0, mood: 3, energy: 18)
                            say("它蜷成一团，歇了会儿")
                        }
                    }
                    .padding(.top, 22)

                    HStack(spacing: 10) {
                        BX.GhostButton(title: "每日签到") { app.go(.checkin) }
                        BX.GhostButton(title: "派它 PK") { runPK() }
                        BX.GhostButton(title: "积分商店") { app.go(.shop) }
                    }
                    .padding(.top, 10)
                }
                .padding(.horizontal, 22)
                .padding(.top, 24)
                .padding(.bottom, 30)
            }
        }
        .bxToast($toast)
        .sheet(item: $pk) { r in
            PKResultView(result: r) { pk = nil }
                .presentationDetents([.height(320)])
        }
        .onAppear { app.refreshProfile() }
    }

    private func say(_ s: String) {
        withAnimation { bubble = s }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation { bubble = nil }
        }
    }

    private func runPK() {
        app.profile.resetDailyIfNeeded()
        guard app.profile.pkToday < app.profile.pkCapacity else {
            toast = "今天 PK 次数用完了，明天再来"; return
        }
        let power = app.profile.petFull + app.profile.petMood + app.profile.petEnergy
        let opponents = ["dog", "cat", "ghost", "alienpet", "robotpet", "mouse", "powerbank",
                         "pencilcase", "thermos", "earbuds", "slipper", "football",
                         "basketball", "hairdryer", "phone"]
        let opp = opponents.randomElement() ?? "dog"
        let oppPower = 130 + Int.random(in: 0..<90)
        let win = Int.random(in: 0..<(power + oppPower)) < power
        let gain = win ? 10 : 3
        app.profile.addPoints(gain)
        app.profile.petMeet += 1
        app.profile.pkToday += 1
        if win { app.profile.petWins += 1 } else { app.profile.petLosses += 1 }
        app.profile.save()
        Haptics.heavy()
        pk = PKResult(win: win, gain: gain, opponent: opp, mine: app.profile.pet)
    }
}

// MARK: - 状态条（安卓 statBar：56 标签 + 180×14 槽 + 数值）

struct StatBar: View {
    let label: String
    let value: Int
    let color: Color
    var text: String? = nil

    var body: some View {
        HStack(spacing: 0) {
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(BX.ink2)
                .frame(width: 56, alignment: .leading)

            ZStack(alignment: .leading) {
                Capsule().fill(Color.black.opacity(0.13))
                Capsule()
                    .fill(color)
                    .frame(width: 180 * CGFloat(max(0, min(100, value))) / 100)
            }
            .frame(width: 180, height: 14)

            Text(text ?? "\(max(0, min(100, value)))")
                .font(.system(size: 12))
                .foregroundColor(BX.sub)
                .padding(.leading, 10)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - PK 结果

struct PKResult: Identifiable {
    let id = UUID()
    let win: Bool
    let gain: Int
    let opponent: String
    let mine: String
}

struct PKResultView: View {
    let result: PKResult
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text("PK 结果")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(BX.ink)
                .padding(.top, 20)

            HStack(alignment: .bottom, spacing: 18) {
                VStack(spacing: 4) {
                    Text(PetLexicon.petLabel(result.opponent))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundColor(BX.ink)
                    Group {
                        if let img = UIImage(named: result.opponent) {
                            Image(uiImage: img).resizable().scaledToFit()
                        } else {
                            ProgramPet(id: result.opponent)
                        }
                    }
                    .frame(width: 64, height: 64)
                }

                Text("VS")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(BX.warmDeep)
                    .padding(.bottom, 24)

                VStack(spacing: 4) {
                    Text(PetLexicon.petLabel(result.mine))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundColor(BX.ink)
                    Group {
                        if let img = UIImage(named: result.mine) {
                            Image(uiImage: img).resizable().scaledToFit()
                        } else {
                            ProgramPet(id: result.mine)
                        }
                    }
                    .frame(width: 64, height: 64)
                }
            }
            .padding(.top, 12)

            Text((result.win ? "你赢了" : "惜败") + "，+\(result.gain) 积分｜对方：\(PetLexicon.petLabel(result.opponent))")
                .font(.system(size: 14))
                .foregroundColor(BX.ink)
                .padding(.top, 14)

            BX.PrimaryButton(title: "好") { close() }
                .padding(.horizontal, 24)
                .padding(.top, 20)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .background(BX.PageBackground())
    }
}

// MARK: - 安卓用代码画的四只宠物（足球 / 篮球 / 吹风机 / 手机），iOS 同法重画

struct ProgramPet: View {
    let id: String

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                switch id {
                case "football":
                    ZStack {
                        Circle().fill(Color.white)
                        Circle().strokeBorder(Color.black.opacity(0.65), lineWidth: s * 0.02)
                        Circle().fill(Color.black.opacity(0.8)).frame(width: s * 0.26, height: s * 0.26)
                        ForEach(0..<5, id: \.self) { i in
                            Capsule()
                                .fill(Color.black.opacity(0.55))
                                .frame(width: s * 0.03, height: s * 0.2)
                                .offset(y: -s * 0.3)
                                .rotationEffect(.degrees(Double(i) * 72))
                        }
                    }
                    .padding(s * 0.06)
                case "basketball":
                    ZStack {
                        Circle().fill(Color(red: 0.90, green: 0.43, blue: 0.20))
                        Circle().strokeBorder(Color.black.opacity(0.55), lineWidth: s * 0.02)
                        Rectangle().fill(Color.black.opacity(0.45)).frame(width: s, height: s * 0.02)
                        Rectangle().fill(Color.black.opacity(0.45)).frame(width: s * 0.02, height: s)
                        Circle().strokeBorder(Color.black.opacity(0.35), lineWidth: s * 0.02)
                            .frame(width: s * 0.66, height: s * 0.66)
                    }
                    .padding(s * 0.06)
                case "phone":
                    ZStack {
                        RoundedRectangle(cornerRadius: s * 0.14, style: .continuous)
                            .fill(BX.c(0x3A3F47))
                        RoundedRectangle(cornerRadius: s * 0.10, style: .continuous)
                            .fill(BX.c(0xF3E7DC))
                            .padding(s * 0.09)
                        Capsule().fill(BX.c(0xF3E7DC)).frame(width: s * 0.10, height: s * 0.06)
                            .offset(y: s * 0.40)
                    }
                    .padding(s * 0.08)
                case "hairdryer":
                    ZStack {
                        Capsule()
                            .fill(BX.c(0xD9C2B4))
                            .frame(width: s * 0.62, height: s * 0.34)
                            .offset(y: -s * 0.16)
                        RoundedRectangle(cornerRadius: s * 0.06, style: .continuous)
                            .fill(BX.c(0xC6A995))
                            .frame(width: s * 0.18, height: s * 0.30)
                            .offset(x: s * 0.10, y: s * 0.12)
                        Circle()
                            .fill(BX.c(0xEFE0D5))
                            .frame(width: s * 0.18, height: s * 0.18)
                            .offset(y: -s * 0.16)
                    }
                    .padding(s * 0.06)
                default:
                    RoundedRectangle(cornerRadius: s * 0.18, style: .continuous)
                        .fill(BX.c(0xF0E5DC))
                }
            }
        }
    }
}
