//
//  GuessView.swift
//  抱一下 · iOS
//
//  先猜三题：和安卓 1.0.26 同一套题、同一套接口（POST /api/pick + GET /api/pick）。
//  两个人各选一个，看能对上几题；对完停 2.4 秒，接着去「一起做件小事」。
//  右下角「直接抱 →」跳过协作，直接进拥抱（安卓同款）。
//

import SwiftUI

@MainActor
struct GuessView: View {
    @EnvironmentObject private var app: AppState

    private static let labels = ["更想吃哪个", "更喜欢哪个", "更想遇到"]
    private static let questions = [
        ["火锅", "烧烤"],
        ["猫", "狗"],
        ["下雪", "看海"]
    ]

    @State private var picks: [Int] = [-1, -1, -1]
    @State private var answered = 0
    @State private var note = "你们各选一个，看能对上几题"
    @State private var big: String?
    @State private var sub: String?
    @State private var done = false
    @State private var skipCoop = false
    @State private var leaving = false
    @State private var pollLeft = 0
    @State private var showSafety = false

    private var ticket: String? { app.match.currentTicket }

    var body: some View {
        ZStack {
            LinearGradient(colors: [
                Color(red: 0.996, green: 0.980, blue: 0.961),
                Color(red: 0.961, green: 0.906, blue: 0.875)
            ], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()

            GeometryReader { geo in
                ScrollView {
                    VStack {
                        Spacer(minLength: 20)
                        card
                            .padding(.horizontal, 20)
                        Spacer(minLength: 20)
                    }
                    .frame(minHeight: geo.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }

            VStack {
                HStack {
                    Button { leave() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("返回首页")
                    Spacer()
                    Button {
                        Haptics.tap()
                        showSafety = true
                    } label: {
                        Label("安全中心", systemImage: "shield.lefthalf.filled")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(red: 0.541, green: 0.294, blue: 0.180))
                            .padding(.horizontal, 12)
                            .frame(height: 34)
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.88))
                                    .overlay(Capsule().strokeBorder(Color(red: 0.878, green: 0.659, blue: 0.478).opacity(0.5), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("安全中心：举报或拉黑")
                }
                .padding(.horizontal, 8)
                .padding(.top, 4)
                Spacer()
            }
        }
        .edgeBack { leave() }
        .sheet(isPresented: $showSafety) {
            SafetySheet(ticket: ticket ?? "") { msg in
                leaving = true
                app.abortSession()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { Task { @MainActor in Notice.show(msg) } }
            }
            .environmentObject(app)
        }
    }

    private var card: some View {
        VStack(spacing: 0) {
            Text("先猜三题")
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(Color(red: 0.290, green: 0.247, blue: 0.227))
                .frame(maxWidth: .infinity)

            Text(note)
                .font(.system(size: 12.5))
                .foregroundStyle(Color(red: 0.612, green: 0.541, blue: 0.502))
                .frame(maxWidth: .infinity)
                .padding(.top, 7)
                .padding(.bottom, 16)

            ForEach(0..<3, id: \.self) { i in
                Text("\(i + 1) · \(Self.labels[i])")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Color(red: 0.486, green: 0.416, blue: 0.384))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 8)
                    .padding(.bottom, 7)

                HStack(spacing: 10) {
                    ForEach(0..<2, id: \.self) { j in
                        chip(i: i, j: j)
                    }
                }
            }

            if let big {
                Text(big)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(Color(red: 0.910, green: 0.537, blue: 0.478))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20)
                    .padding(.bottom, 4)
            }

            if let sub {
                Text(sub)
                    .font(.system(size: 13))
                    .foregroundStyle(Color(red: 0.549, green: 0.486, blue: 0.455))
                    .frame(maxWidth: .infinity)
            }

            Button {
                skipCoop = true
                skipNow()
            } label: {
                Text("直接抱 →")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Color(red: 0.769, green: 0.706, blue: 0.675))
                    .frame(maxWidth: .infinity, minHeight: 40)
            }
            .buttonStyle(.plain)
            .padding(.top, 16)
        }
        .padding(.horizontal, 20)
        .padding(.top, 26)
        .padding(.bottom, 22)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.95))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(Color(red: 0.910, green: 0.745, blue: 0.690).opacity(0.20), lineWidth: 1)
                )
        )
    }

    private func chip(i: Int, j: Int) -> some View {
        let selected = picks[i] == j
        return Button {
            choose(i: i, j: j)
        } label: {
            Text(Self.questions[i][j])
                .font(.system(size: 15))
                .foregroundStyle(selected ? Color.white : Color(red: 0.549, green: 0.486, blue: 0.455))
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(
                    Capsule()
                        .fill(selected
                              ? Color(red: 0.910, green: 0.537, blue: 0.478)
                              : Color.white.opacity(0.95))
                        .overlay(
                            Capsule().strokeBorder(Color(red: 0.910, green: 0.745, blue: 0.690).opacity(0.33), lineWidth: 1)
                        )
                )
                .opacity(picks[i] >= 0 && !selected ? 0.55 : 1)
        }
        .buttonStyle(.plain)
        .disabled(picks[i] >= 0 || done)
        .accessibilityLabel(Self.questions[i][j])
        .accessibilityAddTraits(selected ? AccessibilityTraits.isSelected : AccessibilityTraits())
    }

    // MARK: - 选一个

    private func choose(i: Int, j: Int) {
        guard picks[i] < 0, !done else { return }
        Haptics.tap()
        picks[i] = j
        answered += 1
        if answered >= 3 { submit() }
    }

    private func submit() {
        note = "等对方选…"
        guard let t = ticket else { finish(sameAs: nil); return }
        let str = picks.map { String($0) }.joined()
        Task {
            if let partner = try? await API.shared.matchPick(ticket: t, picks: str),
               partner.count == 3 {
                showResult(partner)
            } else {
                pollLeft = 10
                poll()
            }
        }
    }

    private func poll() {
        guard !done else { return }
        guard pollLeft > 0, let t = ticket else {
            note = "他没来得及选，先抱吧"
            Task {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                finish(sameAs: nil)
            }
            return
        }
        pollLeft -= 1
        Task {
            if let partner = try? await API.shared.matchPickResult(ticket: t), partner.count == 3 {
                showResult(partner)
            } else {
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                poll()
            }
        }
    }

    private func showResult(_ partner: String) {
        guard !done else { return }
        var same = 0
        let chars = Array(partner)
        for i in 0..<3 where i < chars.count {
            if Int(String(chars[i])) == picks[i] { same += 1 }
        }
        done = true
        switch same {
        case 3:
            big = "三题全中"; sub = "你们像同一个人。"
        case 2:
            big = "中了两题"; sub = "差一点就全中。"
        case 1:
            big = "中了一题"; sub = "至少有一个共识。"
        default:
            big = "一题都没中"; sub = "完全相反的两个人，也挺好。"
        }
        note = "三题里对了 \(same) 题"
        Task {
            try? await Task.sleep(nanoseconds: 2_400_000_000)
            finish(sameAs: nil)
        }
    }

    private func skipNow() {
        guard !done else { return }
        done = true
        finish(sameAs: nil)
    }

    private func finish(sameAs _: Int?) {
        guard !leaving else { return }
        leaving = true
        if skipCoop {
            app.skipGuessToHug()
        } else {
            app.startCoop()
        }
    }

    private func leave() {
        guard !leaving else { return }
        leaving = true
        app.endHug()
    }
}

