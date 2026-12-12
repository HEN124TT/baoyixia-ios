//
//  ShopView.swift
//  抱一下 · iOS
//
//  安卓 buildShop：积分商店 / 「当前积分 ×N　改名卡 ×N」/
//  宠粮×2(20) · 宠粮×5(45) · 状态全满礼包(60) · 额外 PK 次数 +1(15) · 宠物改名卡(30)/
//  底部说明：纯虚拟兑换，不涉及真实购物、支付、订单或物流。
//

import SwiftUI

struct ShopView: View {
    @EnvironmentObject private var app: AppState
    @State private var toast: String?

    private let items: [(name: String, desc: String, cost: Int, glyph: String, color: Color)] = [
        ("宠粮×2", "给它加两顿口粮，饱食度更稳", 20, "粮", BX.c(0xE0A87A)),
        ("宠粮×5", "囤一周口粮，签到间隙也不怕饿", 45, "粮", BX.c(0xE0A87A)),
        ("状态全满礼包", "饱食、心情、体力一次补到 100", 60, "满", BX.c(0x8BB8A8)),
        ("额外 PK 次数 +1", "今天再挑战一场，多攒一次积分机会", 15, "战", BX.c(0xE8897A)),
        ("宠物改名卡", "兑换 1 张改名卡；改名消耗 1 张，且 30 天内不能再改", 30, "名", BX.c(0xB88BB8))
    ]

    var body: some View {
        ZStack {
            BX.PageBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    BX.BackLink(title: "宠物家") { app.go(.petHome) }

                    Text("积分商店")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(BX.ink)

                    Text("当前积分 ×\(app.profile.points)　改名卡 ×\(app.profile.renameCard)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(BX.warmDeep)
                        .padding(.top, 8)
                        .padding(.bottom, 18)

                    ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                        card(idx: idx, item: item)
                            .padding(.bottom, 12)
                    }

                    Text("积分只在 App 内通过 PK 获得；商店兑换虚拟宠粮、状态礼包、PK 次数和改名卡，不涉及真实购物、支付、订单或物流。")
                        .font(.system(size: 11))
                        .foregroundColor(BX.sub)
                        .padding(.top, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 22)
                .padding(.top, 24)
                .padding(.bottom, 30)
            }
        }
        .bxToast($toast)
        .onAppear { app.refreshProfile() }
    }

    private func card(idx: Int, item: (name: String, desc: String, cost: Int, glyph: String, color: Color)) -> some View {
        HStack(spacing: 0) {
            Text(item.glyph)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 38, height: 38)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(item.color))

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(BX.ink)
                Text(item.desc)
                    .font(.system(size: 11.5))
                    .foregroundColor(BX.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, 12)

            Spacer(minLength: 8)

            BX.GhostButton(title: "\(item.cost) 分", enabled: app.profile.points >= item.cost) {
                redeem(idx)
            }
            .frame(width: 84)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(BX.c(0xFFFFFF, 0.97))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(BX.cardStroke, lineWidth: 1)
                )
        )
    }

    private func redeem(_ i: Int) {
        let cost = items[i].cost
        guard app.profile.spendPoints(cost) else {
            toast = "积分不够，先派它 PK 攒积分"; return
        }
        switch i {
        case 0: app.profile.addFood(2)
        case 1: app.profile.addFood(5)
        case 2:
            app.profile.petFull = 100
            app.profile.petMood = 100
            app.profile.petEnergy = 100
            app.profile.save()
        case 3: app.profile.pkBonus += 1; app.profile.save()
        case 4: app.profile.renameCard += 1; app.profile.save()
        default: break
        }
        toast = "兑换成功"
        app.refreshProfile()
    }
}
