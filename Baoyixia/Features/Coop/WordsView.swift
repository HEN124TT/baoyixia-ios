//
//  WordsView.swift
//  抱一下 · iOS
//
//  各写半句：服务端 /api/csync 派到第 7 幕时进来。
//  只能写半句，凑起来是一句话，只给你们看一次，看完就散了（18 秒自动收走）。
//

import SwiftUI

@MainActor
struct WordsView: View {
    @EnvironmentObject private var app: AppState

    @State private var text = ""
    @State private var submitted = false
    @State private var note = "只能写半句，凑起来是一句话"
    @State private var sentence: String?
    @State private var pollLeft = 26
    @State private var leaving = false
    @State private var toast: String?
    @State private var showSafety = false

    private var ticket: String? { app.match.currentTicket }

    var body: some View {
        ZStack {
            LinearGradient(colors: [
                Color(red: 0.996, green: 0.980, blue: 0.961),
                Color(red: 0.953, green: 0.898, blue: 0.863)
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
                    // Guideline 1.2：任何互动页都能一键举报 / 拉黑 / 立即移除内容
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

            if let toast {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.footnote)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.black.opacity(0.72)))
                        .padding(.bottom, 60)
                }
                .transition(.opacity)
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
            Text(sentence == nil ? "各写半句" : "你们两个写的")
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(Color(red: 0.290, green: 0.247, blue: 0.227))
                .frame(maxWidth: .infinity)

            Text(note)
                .font(.system(size: 12.5))
                .foregroundStyle(Color(red: 0.612, green: 0.541, blue: 0.502))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 7)
                .padding(.bottom, 16)

            if let sentence {
                Text(sentence)
                    .font(.system(size: 19))
                    .foregroundStyle(Color(red: 0.290, green: 0.247, blue: 0.227))
                    .lineSpacing(6)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 18)
                    .padding(.bottom, 10)

                HStack(spacing: 18) {
                    Button {
                        Haptics.tap()
                        showSafety = true
                    } label: {
                        Label("举报这句", systemImage: "flag")
                            .font(.system(size: 12.5))
                            .foregroundStyle(Color(red: 0.612, green: 0.541, blue: 0.502))
                    }
                    .buttonStyle(.plain)

                    Button {
                        Haptics.tap()
                        showSafety = true
                    } label: {
                        Label("拉黑对方", systemImage: "hand.raised")
                            .font(.system(size: 12.5))
                            .foregroundStyle(Color(red: 0.612, green: 0.541, blue: 0.502))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.bottom, 4)

                Button {
                    Haptics.success()
                    endWords()
                } label: {
                    Text("记住了")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color(red: 0.541, green: 0.294, blue: 0.180))
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.white)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(Color(red: 0.878, green: 0.659, blue: 0.478), lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)
                .padding(.top, 12)
            } else {
                TextField("比如：今天的风很大", text: $text)
                    .font(.system(size: 16))
                    .textInputAutocapitalization(.never)
                    .padding(.horizontal, 16)
                    .frame(height: 50)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white.opacity(0.95))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Color(red: 0.910, green: 0.745, blue: 0.690).opacity(0.33), lineWidth: 1)
                            )
                    )
                    .disabled(submitted)
                    .submitLabel(.done)
                    .onSubmit { submit() }

                Button {
                    submit()
                } label: {
                    Text("写上")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Theme.accent)
                        )
                }
                .buttonStyle(.plain)
                .padding(.top, 14)
                .opacity(submitted ? 0 : 1)
                .disabled(submitted)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 26)
        .padding(.bottom, 24)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(Color(red: 0.910, green: 0.745, blue: 0.690).opacity(0.20), lineWidth: 1)
                )
        )
    }

    // MARK: - 交半句

    private func submit() {
        guard !submitted else { return }
        let s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else {
            showToast("写点什么吧")
            return
        }
        guard let t = ticket else { endWords(); return }
        submitted = true
        note = "等对方写…"
        Task {
            do {
                let obj = try await API.shared.matchSay(ticket: t, text: s)
                if let partner = obj, !partner.isEmpty {
                    showSentence(mine: s, theirs: partner)
                } else {
                    pollLeft = 26
                    poll(mine: s)
                }
            } catch {
                endWords()
            }
        }
    }

    private func poll(mine: String) {
        guard sentence == nil, let t = ticket else { return }
        guard pollLeft > 0 else {
            note = "对方还没写完，先抱吧"
            Task {
                try? await Task.sleep(nanoseconds: 1_600_000_000)
                endWords()
            }
            return
        }
        pollLeft -= 1
        Task {
            if let partner = try? await API.shared.matchWords(ticket: t), !partner.isEmpty {
                showSentence(mine: mine, theirs: partner)
            } else {
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                poll(mine: mine)
            }
        }
    }

    private func showSentence(mine: String, theirs: String) {
        submitted = true
        sentence = mine + "，" + theirs + "。"
        note = "这句话只给你们看一次，看完就散了"
        Haptics.success()
        Task {
            try? await Task.sleep(nanoseconds: 18_000_000_000)
            if sentence != nil { endWords() }
        }
    }

    private func showToast(_ s: String) {
        withAnimation(.easeInOut(duration: 0.18)) { toast = s }
        Task {
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            withAnimation(.easeInOut(duration: 0.2)) { toast = nil }
        }
    }

    private func endWords() {
        guard !leaving else { return }
        leaving = true
        app.startHug(realPartner: true)
    }

    private func leave() {
        guard !leaving else { return }
        leaving = true
        app.endHug()
    }
}

