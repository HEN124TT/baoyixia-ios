//
//  RPSView.swift
//  抱一下 · iOS
//
//  安卓拥抱页里的猜拳小游戏：「选一个你要出的拳」石头 · 剪刀 · 布，
//  出完给一句结果，双方都能看到；不占主流程。
//

import SwiftUI

struct RPSChoice {
    let mine: Int          // 0 石头 1 剪刀 2 布
    let theirs: Int

    var mineText: String { ["石头", "剪刀", "布"][mine] }
    var theirsText: String { ["石头", "剪刀", "布"][theirs] }

    /// 0 平 1 我赢 2 我输
    var result: Int {
        if mine == theirs { return 0 }
        if (mine == 0 && theirs == 1) || (mine == 1 && theirs == 2) || (mine == 2 && theirs == 0) { return 1 }
        return 2
    }

    var caption: String {
        switch result {
        case 1: return "（你出\(mineText)，他出\(theirsText)——你赢了。）"
        case 2: return "（你出\(mineText)，他出\(theirsText)——他赢了。）"
        default: return "（都出了\(mineText)，平了。）"
        }
    }
}

struct RPSView: View {
    let onClose: () -> Void
    let onPlay: (RPSChoice) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text("选一个你要出的拳")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(BX.ink)
                .padding(.top, 22)

            HStack(spacing: 12) {
                ForEach(0..<3, id: \.self) { i in
                    Button {
                        Haptics.tap()
                        onPlay(RPSChoice(mine: i, theirs: Int.random(in: 0..<3)))
                        onClose()
                    } label: {
                        Text(["石头", "剪刀", "布"][i])
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(BX.warmDeep)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(BX.c(0xFFEFDC))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .strokeBorder(BX.c(0xE0A87A), lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 18)

            Text("出完只给你们两个人看")
                .font(.system(size: 11.5))
                .foregroundColor(BX.faint)
                .padding(.top, 14)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .background(BX.PageBackground())
    }
}
