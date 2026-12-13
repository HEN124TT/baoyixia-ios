//
//  EntryView.swift
//  抱一下 · iOS
//
//  第一屏就是登录页（安卓同款）：
//  手机号 + 验证码 + 出生年份 + 勾协议 → 进去；或走微信 / Apple。
//  登录成功后不会直接进首页，而是先「选人物」→「选宠物」→ 才进抱一下。
//
//  Apple 登录走系统真正的授权弹窗（ASAuthorizationController），
//  拿到 Apple 返回的稳定用户标识再换服务端 token，绝不本地伪造一个 id 蒙过去。
//

import SwiftUI
import AuthenticationServices

// MARK: - 登录（首页）

struct EntryView: View {
    @EnvironmentObject private var app: AppState

    @State private var phone = ""
    @State private var code = ""
    @State private var year = ""
    @State private var agreed = false
    @State private var msg = ""
    @State private var sending = false
    @State private var seconds = 0
    @State private var busy = false
    @State private var appleBusy = false
    @State private var toast: String?

    var body: some View {
        ZStack {
            BX.PageBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("抱一下")
                        .font(.system(size: 32, weight: .bold))
                        .kerning(4)
                        .foregroundColor(BX.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 26)

                    Text("先抱一下，再各走各的")
                        .font(.system(size: 13.5))
                        .foregroundColor(BX.sub)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .padding(.bottom, 22)

                    BX.label("手机号登录 / 注册")

                    BX.Field(placeholder: "手机号", text: $phone, keyboard: .numberPad, limit: 11)
                        .padding(.bottom, 10)

                    HStack(spacing: 8) {
                        BX.Field(placeholder: "验证码", text: $code, keyboard: .numberPad, limit: 6)

                        Button {
                            Task { await sendCode() }
                        } label: {
                            Text(sending ? "发送中…" : (seconds > 0 ? "\(seconds)s 后重发" : "获取验证码"))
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
                    .onChange(of: code) { _, v in
                        // 验证码输满 6 位自动登录，不用再找按钮
                        guard v.count == 6, !busy, !appleBusy else { return }
                        if phone.range(of: "^1\\d{10}$", options: .regularExpression) == nil {
                            msg = "手机号还没填对"; return
                        }
                        if year.range(of: "^\\d{4}$", options: .regularExpression) == nil {
                            msg = "验证码收到，还差出生年份"; return
                        }
                        if agreed { Task { await submit() } } else { msg = "验证码收到，勾选协议后就能进" }
                    }

                    BX.Field(placeholder: "出生年份", text: $year, keyboard: .numberPad, limit: 4)
                        .padding(.top, 10)

                    if !msg.isEmpty {
                        Text(msg)
                            .font(.system(size: 12))
                            .foregroundColor(BX.accentInk)
                            .padding(.top, 8)
                            .fixedSize(horizontal: false, vertical: true)
                    }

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
                        .padding(.top, 14)
                    }
                    .buttonStyle(.plain)

                    BX.PrimaryButton(title: busy ? "正在验证验证码…" : "注册 / 登录", enabled: !busy && !appleBusy) {
                        Task { await submit() }
                    }
                    .padding(.top, 14)

                    Text("或")
                        .font(.system(size: 11.5))
                        .foregroundColor(BX.sub)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 16)
                        .padding(.bottom, 10)

                    wechatRow

                    appleButton
                        .padding(.top, 10)

                    if appleBusy {
                        Text("正在等 Apple 授权…")
                            .font(.system(size: 11.5))
                            .foregroundColor(BX.faint)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 8)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 28)
            }
        }
        .bxToast($toast)
        .onDisappear { seconds = 0 }
        .onAppear { AudioPlayer.shared.startBGMMenu() }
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

    /// Apple 登录按钮：走 ASAuthorizationController，点下去一定会弹 Apple 的系统授权确认框
    private var appleButton: some View {
        Button {
            appleBusy = true
            msg = ""
            AppleAuthHelper.shared.start { outcome in
                switch outcome {
                case .success(let cred):
                    app.rememberAppleSub(cred.sub)
                    Task { await appleLogin(cred) }
                case .cancelled:
                    appleBusy = false
                    msg = ""
                case .failed(let why):
                    appleBusy = false
                    msg = why
                }
            }
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "apple.logo")
                    .font(.system(size: 17, weight: .medium))
                Text("通过 Apple 继续")
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundColor(BX.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                Capsule()
                    .fill(Color.white)
                    .overlay(Capsule().strokeBorder(BX.c(0x1C1C1E, 0.85), lineWidth: 1))
            )
            .opacity(busy || appleBusy ? 0.6 : 1)
        }
        .buttonStyle(.plain)
        .disabled(busy || appleBusy)
    }

    // MARK: 动作

    private func sendCode() async {
        guard phone.range(of: "^1\\d{10}$", options: .regularExpression) != nil else {
            msg = "手机号要 11 位"; return
        }
        sending = true
        msg = "正在发送验证码…"
        do {
            try await API.shared.sendCode(phone: phone)
            sending = false
            code = ""
            msg = "验证码已发送，输 6 位自动登录"
            seconds = 60
            while seconds > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                seconds -= 1
            }
        } catch {
            sending = false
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
            toast = s.isNew ? "注册成功，先挑一个你" : "欢迎回来"
        } catch {
            msg = (error as? APIError)?.message ?? "网络没连上，验证码未完成，请检查网络后重试"
        }
    }

    private func appleLogin(_ cred: AppleCredential) async {
        defer { appleBusy = false }
        do {
            let s = try await API.shared.loginWithApple(identityToken: cred.identityToken, sub: cred.sub)
            if let n = cred.fullName, !n.isEmpty, app.profile.name.isEmpty || app.profile.name == "抱抱用户" {
                app.profile.name = n
                app.profile.save()
            }
            app.finishSignIn(s, phone: app.profile.phone, year: year)
            toast = s.isNew ? "注册成功，先挑一个你" : "欢迎回来"
        } catch {
            msg = (error as? APIError)?.message ?? "Apple 登录没完成，可以再试一次"
        }
    }
}

// MARK: - 旧注册页（保留兼容，不再被路由）

struct RegisterView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        EntryView().environmentObject(app)
    }
}

// MARK: - 旧登录页（保留兼容，不再被路由）

struct LoginView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        EntryView().environmentObject(app)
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
        .accessibilityLabel("形象")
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

// MARK: - Apple 授权（真正的系统弹窗）

/// Apple 授权拿回来的凭据：sub 是稳定用户标识，identityToken 是 Apple 签名的 JWT（服务端要验签）
struct AppleCredential {
    let sub: String
    let identityToken: String
    let fullName: String?
}

/// 用 ASAuthorizationController 直接发起 Apple 登录，
/// 保证每次点都会弹出系统账户确认框；拿到的 user 才是 Apple 的稳定标识。
final class AppleAuthHelper: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    static let shared = AppleAuthHelper()

    enum Outcome {
        case success(AppleCredential)
        case cancelled
        case failed(String)
    }

    private var completion: ((Outcome) -> Void)?

    func start(_ completion: @escaping (Outcome) -> Void) {
        self.completion = completion
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        for scene in scenes {
            if let key = scene.windows.first(where: { $0.isKeyWindow }) { return key }
        }
        if let first = scenes.first?.windows.first { return first }
        return ASPresentationAnchor()
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        defer { completion = nil }
        guard let cred = authorization.credential as? ASAuthorizationAppleIDCredential else {
            completion?(.failed("Apple 没把账号给过来，再点一次试试"))
            return
        }
        guard let data = cred.identityToken, let jwt = String(data: data, encoding: .utf8), !jwt.isEmpty else {
            completion?(.failed("Apple 没返回身份凭证，再点一次试试"))
            return
        }
        var name: String?
        if let f = cred.fullName {
            let s = [f.familyName, f.givenName].compactMap { $0 }.joined()
            if !s.isEmpty { name = s }
        }
        completion?(.success(AppleCredential(sub: cred.user, identityToken: jwt, fullName: name)))
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithError error: Error) {
        defer { completion = nil }
        let e = error as? ASAuthorizationError
        switch e?.code {
        case .canceled:
            completion?(.cancelled)
        case .unknown:
            completion?(.failed("Apple 登录没连上（可能系统没登录 Apple ID），可以先用手机号登录"))
        default:
            completion?(.failed("Apple 登录没完成，再试一次"))
        }
    }
}