//
//  SignInView.swift
//  抱一下 · iOS
//
//  三个登录入口（对齐安卓三个入口，只把「微信」换成苹果要求的 Apple 登录）：
//  ① 通过 Apple 登录（首选，排最上面）
//  ② 手机号 + 短信验证码
//  ③ 手机号直接登录（本机号码，运营商校验；当前版本先引导到验证码）
//  微信登录保持占位，与安卓一致：未签约前不创建账号。
//

import SwiftUI
import AuthenticationServices

struct SignInView: View {
    @EnvironmentObject private var app: AppState
    @State private var legal: LegalSheet.Kind?
    @State private var showPhone = false
    @State private var tip: String?

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)

            VStack(spacing: 12) {
                InfinityMark().frame(width: 92, height: 58)
                Text("抱一下")
                    .font(.system(size: 32, weight: .semibold, design: .rounded))
                Text("和陌生人抱一下，然后各走各的")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 24)

            VStack(spacing: 12) {
                // ① Apple 登录：系统按钮，审核要求原生样式
                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.fullName, .email]
                } onCompletion: { result in
                    handleApple(result)
                }
                .signInWithAppleButtonStyle(.black)
                .frame(height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                // ② 验证码登录
                Button {
                    tip = nil
                    showPhone = true
                    Haptics.tap()
                } label: {
                    Text("用验证码登录")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 16))
                .tint(Theme.accent)

                // ③ 手机号直接登录（本机号码）
                Button {
                    tip = "本机号码登录需要运营商校验，当前版本请用「验证码登录」：一样不填密码，号码验证一次就好。"
                    Haptics.tap()
                } label: {
                    Text("手机号直接登录")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Theme.hairline, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)

                // 微信：与安卓一致，未签约前只提示
                Button {
                    tip = "微信登录还没有签约开放，先用上面的方式进来吧。"
                } label: {
                    Text("微信登录（暂未开放）")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)

                if let tip {
                    Text(tip)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 4)
                }
            }
            .padding(.horizontal, 24)

            Spacer(minLength: 20)

            VStack(spacing: 8) {
                HStack(spacing: 4) {
                    Button("用户协议") { legal = .agreement }
                    Text("·").foregroundStyle(.tertiary)
                    Button("隐私政策") { legal = .privacy }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .buttonStyle(.plain)

                Text("登录即表示你已年满 18 周岁，并同意上述条款。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(.bottom, 14)
        }
        .background(Theme.pageBackground.ignoresSafeArea())
        .sheet(isPresented: $showPhone) {
            PhoneAuthView().environmentObject(app)
        }
        .sheet(item: $legal) { kind in LegalSheet(kind: kind) }
    }

    private func handleApple(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .failure:
            tip = "Apple 登录没有完成，可以再试一次，或用验证码登录。"
        case .success(let auth):
            guard let cred = auth.credential as? ASAuthorizationAppleIDCredential else {
                tip = "Apple 登录没有拿到账号，请重试。"
                return
            }
            let sub = cred.user
            app.rememberAppleSub(sub)
            Task {
                do {
                    let session = try await API.shared.loginWithApple(sub: sub)
                    app.signIn(session)
                } catch {
                    tip = error.localizedDescription
                }
            }
        }
    }
}
