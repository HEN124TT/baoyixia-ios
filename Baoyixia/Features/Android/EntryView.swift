//
//  EntryView.swift
//  抱一下 · iOS
//
//  安卓 1.0.26 的入口页 / 注册页 / 登录页，一页不落照搬：
//  「抱一下」「先抱一下，再各走各的」「注册账号」「已有账号，登录」
//  注册页：短信验证登录 + 出生年份 + 选一个形象（两组横滑轮）+ 协议勾选 + 微信登录
//  Apple 登录作为允许的登录差异，额外挂一行。
//

import SwiftUI

// MARK: - 入口

struct EntryView: View {
    @EnvironmentObject private var app: AppState
    @State private var toast: String?

    var body: some View {
        ZStack {
            BX.PageBackground()

            VStack(spacing: 0) {
                Spacer(minLength: 0)

                Text("抱一下")
                    .font(.system(size: 32, weight: .bold))
                    .kerning(4)
                    .foregroundColor(BX.ink)
                    .frame(maxWidth: .infinity)

                Text("先抱一下，再各走各的")
                    .font(.system(size: 13.5))
                    .foregroundColor(BX.sub)
                    .padding(.top, 10)
                    .padding(.bottom, 36)

                BX.PrimaryButton(title: "注册账号") { app.go(.register) }

                BX.GhostButton(title: "已有账号，登录") { app.go(.login) }
                    .padding(.top, 14)

                Button {
                    app.openAgreement()
                } label: {
                    Text("注册即代表同意《用户协议》与《隐私政策》")
                        .font(.system(size: 11))
                        .foregroundColor(BX.sub)
                        .padding(.top, 28)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 28)
            .padding(.top, 60)
            .padding(.bottom, 20)
        }
        .bxToast($toast)
        .onAppear { AudioPlayer.shared.startBGMMenu() }
    }
}

// MARK: - 注册

struct RegisterView: View {
    @EnvironmentObject private var app: AppState

    @State private var phone = ""
    @State private var code = ""
    @State private var year = ""
    @State private var agreed = false
    @State private var msg = ""
    @State private var sending = false
    @State private var seconds = 0
    @State private var busy = false
    @State private var toast: String?

    var body: some View {
        ZStack {
            BX.PageBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    BX.BackLink(title: "返回") { app.go(.entry) }

                    Text("注册 / 登录")
                        .font(.system(size: 26, weight: .bold))
                        .kerning(2)
                        .foregroundColor(BX.ink)
                        .frame(maxWidth: .infinity)

                    Text("选择一种方式进入抱一下")
                        .font(.system(size: 12.5))
                        .foregroundColor(BX.sub)
                        .padding(.top, 8)
                        .padding(.bottom, 18)
                        .frame(maxWidth: .infinity)

                    BX.label("短信验证登录")

                    BX.Field(placeholder: "手机号", text: $phone, keyboard: .numberPad, limit: 11)
                        .padding(.bottom, 10)

                    HStack(spacing: 8) {
                        BX.Field(placeholder: "验证码", text: $code, keyboard: .numberPad, limit: 6)

                        Button {
                            Task { await sendCode() }
                        } label: {
                            Text(seconds > 0 ? "\(seconds)s 后重发" : "获取验证码")
                                .font(.system(size: 12.5))
                                .foregroundColor(BX.accentInk)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(BX.c(0xF7E4DC)))
                                .opacity(sending || seconds > 0 ? 0.55 : 1)
                        }
                        .buttonStyle(.plain)
                        .disabled(sending || seconds > 0)
                    }

                    BX.Field(placeholder: "出生年份", text: $year, keyboard: .numberPad, limit: 4)
                        .padding(.top, 10)

                    if !msg.isEmpty {
                        Text(msg)
                            .font(.system(size: 12))
                            .foregroundColor(BX.accentInk)
                            .padding(.top, 8)
                    }

                    BX.label("选一个形象")
                    SkinReel(ids: PetLexicon.rowF, side: "f")

                    SkinReel(ids: PetLexicon.rowM, side: "m")

                    Button {
                        agreed.toggle()
                    } label: {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: agreed ? "checkmark.square.fill" : "square")
                                .foregroundColor(agreed ? BX.coral : BX.faint)
                            HStack(spacing: 0) {
                                Text("我已阅读").foregroundColor(BX.ink2)
                                Button("《用户协议》") { app.openAgreement() }
                                    .foregroundColor(BX.accentInk)
                                Text("和").foregroundColor(BX.ink2)
                                Button("《隐私政策》") { app.openAgreement() }
                                    .foregroundColor(BX.accentInk)
                            }
                            .font(.system(size: 12))
                        }
                        .padding(.top, 12)
                    }
                    .buttonStyle(.plain)

                    BX.PrimaryButton(title: busy ? "正在验证验证码…" : "短信验证注册 / 登录", enabled: !busy) {
                        Task { await submit() }
                    }
                    .padding(.top, 14)

                    Text("或")
                        .font(.system(size: 11.5))
                        .foregroundColor(BX.sub)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 16)
                        .padding(.bottom, 8)

                    wechatRow

                    appleRow
                        .padding(.top, 10)
                }
                .padding(.horizontal, 22)
                .padding(.top, 28)
                .padding(.bottom, 24)
            }
        }
        .bxToast($toast)
        .onDisappear { seconds = 0 }
    }

    private var wechatRow: some View {
        Button {
            toast = "微信登录还没签约，敬请期待"
        } label: {
            Text("微信登录")
                .font(.system(size: 15))
                .foregroundColor(BX.c(0x07C160))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(
                    Capsule()
                        .fill(BX.c(0x07C160, 0.07))
                        .overlay(Capsule().strokeBorder(BX.c(0x07C160, 0.5), lineWidth: 1))
                )
        }
        .buttonStyle(.plain)
    }

    private var appleRow: some View {
        Button {
            Task { await appleLogin() }
        } label: {
            Text("Apple 登录")
                .font(.system(size: 15))
                .foregroundColor(BX.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(
                    Capsule()
                        .fill(BX.c(0xFFFFFF, 0.9))
                        .overlay(Capsule().strokeBorder(BX.ghostStroke, lineWidth: 1))
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: 动作

    private func sendCode() async {
        guard phone.range(of: "^1\\d{10}$", options: .regularExpression) != nil else {
            msg = "手机号要 11 位"; return
        }
        sending = true
        defer { sending = false }
        do {
            try await API.shared.sendCode(phone: phone)
            code = ""
            msg = "验证码已发送，5 分钟内有效"
            seconds = 60
            while seconds > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                seconds -= 1
            }
        } catch {
            msg = (error as? APIError)?.message ?? "连不上，检查一下网络再试"
        }
    }

    private func submit() async {
        guard agreed else { msg = "请先勾选并阅读《用户协议》和《隐私政策》"; return }
        guard phone.range(of: "^1\\d{10}$", options: .regularExpression) != nil else { msg = "手机号要 11 位"; return }
        guard code.range(of: "^\\d{6}$", options: .regularExpression) != nil else { msg = "验证码要 6 位数字"; return }
        guard year.range(of: "^\\d{4}$", options: .regularExpression) != nil else { msg = "出生年份要填 4 位"; return }
        let age = Calendar.current.component(.year, from: Date()) - (Int(year) ?? 2000)
        guard age >= 18 else { msg = "这个拥抱，先留给你长大以后"; return }

        busy = true
        msg = "正在验证验证码…"
        defer { busy = false }
        do {
            let s = try await API.shared.login(phone: phone, code: code)
            app.finishSignIn(s, phone: phone, year: year)
            toast = s.isNew ? "注册成功，欢迎来到抱一下" : "欢迎回来"
        } catch {
            msg = (error as? APIError)?.message ?? "网络没连上，验证码未完成，请检查网络后重试"
        }
    }

    private func appleLogin() async {
        do {
            let s = try await API.shared.loginWithApple(sub: app.appleSub.isEmpty ? UUID().uuidString : app.appleSub)
            app.finishSignIn(s, phone: "", year: year)
            toast = "欢迎回来"
        } catch {
            msg = (error as? APIError)?.message ?? "Apple 登录没完成，可以再试一次"
        }
    }
}

// MARK: - 登录（老用户：手机号 + 验证码 + 年份 + 选形象 → 进去）

struct LoginView: View {
    @EnvironmentObject private var app: AppState

    @State private var phone = ""
    @State private var code = ""
    @State private var year = ""
    @State private var msg = ""
    @State private var sending = false
    @State private var seconds = 0
    @State private var busy = false
    @State private var toast: String?

    var body: some View {
        ZStack {
            BX.PageBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    BX.BackLink(title: "返回") { app.go(.entry) }

                    Text("抱一下")
                        .font(.system(size: 32, weight: .bold))
                        .kerning(4)
                        .foregroundColor(BX.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 16)

                    BX.Field(placeholder: "手机号", text: $phone, keyboard: .numberPad, limit: 11)

                    HStack(spacing: 8) {
                        BX.Field(placeholder: "验证码", text: $code, keyboard: .numberPad, limit: 6)
                        Button {
                            Task { await sendCode() }
                        } label: {
                            Text(seconds > 0 ? "\(seconds)s 后重发" : "获取验证码")
                                .font(.system(size: 12.5))
                                .foregroundColor(BX.accentInk)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(BX.c(0xF7E4DC)))
                                .opacity(sending || seconds > 0 ? 0.55 : 1)
                        }
                        .buttonStyle(.plain)
                        .disabled(sending || seconds > 0)
                    }
                    .padding(.top, 10)

                    if !msg.isEmpty {
                        Text(msg)
                            .font(.system(size: 12))
                            .foregroundColor(BX.accentInk)
                            .padding(.top, 8)
                    }

                    BX.Field(placeholder: "出生年份", text: $year, keyboard: .numberPad, limit: 4)
                        .padding(.top, 10)

                    SkinReel(ids: PetLexicon.rowF, side: "f")
                    SkinReel(ids: PetLexicon.rowM, side: "m")

                    BX.PrimaryButton(title: busy ? "正在验证验证码…" : "进去", enabled: !busy) {
                        Task { await enter() }
                    }
                    .padding(.top, 16)

                    HStack(spacing: 8) {
                        Button("《用户协议》") { app.openAgreement() }
                        Button("《隐私政策》") { app.openAgreement() }
                    }
                    .font(.system(size: 11))
                    .foregroundColor(BX.sub)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)

                    Button {
                        toast = "微信登录还没签约，敬请期待"
                    } label: {
                        Text("微信登录")
                            .font(.system(size: 15))
                            .foregroundColor(BX.c(0x07C160))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                Capsule()
                                    .fill(BX.c(0x07C160, 0.07))
                                    .overlay(Capsule().strokeBorder(BX.c(0x07C160, 0.5), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 12)

                    Button {
                        Task {
                            do {
                                let s = try await API.shared.loginWithApple(sub: app.appleSub.isEmpty ? UUID().uuidString : app.appleSub)
                                app.finishSignIn(s, phone: "", year: year)
                            } catch {
                                msg = (error as? APIError)?.message ?? "Apple 登录没完成，可以再试一次"
                            }
                        }
                    } label: {
                        Text("Apple 登录")
                            .font(.system(size: 15))
                            .foregroundColor(BX.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                Capsule()
                                    .fill(BX.c(0xFFFFFF, 0.9))
                                    .overlay(Capsule().strokeBorder(BX.ghostStroke, lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 10)
                }
                .padding(.horizontal, 22)
                .padding(.top, 28)
                .padding(.bottom, 24)
            }
        }
        .bxToast($toast)
        .onDisappear { seconds = 0 }
    }

    private func sendCode() async {
        guard phone.range(of: "^1\\d{10}$", options: .regularExpression) != nil else { msg = "手机号要 11 位"; return }
        sending = true
        defer { sending = false }
        do {
            try await API.shared.sendCode(phone: phone)
            code = ""
            msg = "验证码已发送，5 分钟内有效"
            seconds = 60
            while seconds > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                seconds -= 1
            }
        } catch {
            msg = (error as? APIError)?.message ?? "连不上，检查一下网络再试"
        }
    }

    private func enter() async {
        guard phone.range(of: "^1\\d{10}$", options: .regularExpression) != nil else { msg = "手机号要 11 位"; return }
        guard code.range(of: "^\\d{6}$", options: .regularExpression) != nil else { msg = "验证码要 6 位数字"; return }
        guard year.range(of: "^\\d{4}$", options: .regularExpression) != nil else { msg = "出生年份要填 4 位"; return }
        let age = Calendar.current.component(.year, from: Date()) - (Int(year) ?? 2000)
        guard age >= 18 else { msg = "这个拥抱，先留给你长大以后"; return }

        busy = true
        msg = "正在验证验证码…"
        defer { busy = false }
        do {
            let s = try await API.shared.login(phone: phone, code: code)
            app.finishSignIn(s, phone: phone, year: year)
            toast = s.isNew ? "注册成功，欢迎来到抱一下" : "欢迎回来"
        } catch {
            msg = (error as? APIError)?.message ?? "连不上，检查一下网络再试"
        }
    }
}

// MARK: - 形象横滑轮（安卓 buildReel / pickItem / randomItem）

struct SkinReel: View {
    @EnvironmentObject private var app: AppState
    let ids: [String]
    let side: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ids, id: \.self) { id in
                    card(id)
                }
                randomCard
            }
            .padding(.horizontal, 2)
            .padding(.top, 2)
            .padding(.bottom, 4)
        }
    }

    private func card(_ id: String) -> some View {
        let selected = app.profile.skin == id && app.profile.side == side
        let isMyst = id == "myst"
        return Button {
            app.pickSkin(id: id, side: side)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isMyst ? BX.c(0xF0EAFF, 0.85) : BX.c(0xFFFFFF, 0.60))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(
                                selected
                                    ? (isMyst ? BX.c(0x8B78CC) : BX.coral)
                                    : (isMyst ? BX.c(0x8B78CC, 0.5) : BX.border.opacity(0.2)),
                                lineWidth: 1.2
                            )
                    )

                if let img = UIImage(named: id) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .padding(2)
                }
            }
            .frame(width: 84, height: 106)
            .scaleEffect(selected ? 1.02 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(PetLexicon.skinLabel(id))
    }

    private var randomCard: some View {
        Button {
            app.pickRandomSkin(side: side)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(BX.c(0xFFF4EA, 0.80))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(BX.border.opacity(0.53), lineWidth: 1)
                    )
                Text("?")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(BX.accentInk)
            }
            .frame(width: 84, height: 106)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("随机换一个形象")
    }
}
