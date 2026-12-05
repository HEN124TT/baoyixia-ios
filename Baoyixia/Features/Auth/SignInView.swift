//
//  SignInView.swift
//  抱一下 · iOS
//
//  首屏：Sign in with Apple（系统原生按钮）+ 游客入口。
//  按 App Store 审核要求（5.1.1）：提供登录就必须同时允许不登录也能用，
//  所以「先随便逛逛」和登录按钮同等显眼。
//

import SwiftUI
import AuthenticationServices
import CryptoKit

struct SignInView: View {
    @EnvironmentObject private var app: AppState
    @State private var errorText: String?
    @State private var busy = false
    @State private var showAgreement = false
    @State private var showPrivacy = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)

            // 品牌区
            VStack(spacing: 14) {
                InfinityMark()
                    .frame(width: 96, height: 60)

                Text("抱一下")
                    .font(.system(size: 34, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)

                Text("和陌生人抱一下，然后各走各的")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)

            Spacer(minLength: 28)

            // 三条产品承诺（用 SF Symbol，不用自绘图标）
            VStack(alignment: .leading, spacing: 18) {
                FeatureRow(symbol: "hand.raised.slash", title: "不留聊天记录",
                           detail: "抱完就散，没有会话、没有历史")
                FeatureRow(symbol: "person.crop.circle.badge.questionmark", title: "不露脸、不填资料",
                           detail: "不用手机号，不用真实性别，不传头像")
                FeatureRow(symbol: "heart.text.square", title: "免费的",
                           detail: "没有内购、没有广告")
            }
            .padding(.horizontal, 28)

            Spacer(minLength: 32)

            VStack(spacing: 14) {
                // 系统原生「通过 Apple 登录」按钮
                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = []      // 不要姓名、不要邮箱：我们不需要
                    request.nonce = AppleNonce.makeHashed()
                } onCompletion: { result in
                    handle(result)
                }
                .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                .frame(height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .disabled(busy)
                .accessibilityLabel("通过 Apple 登录")

                Button {
                    app.continueAsGuest()
                } label: {
                    Text("先随便逛逛")
                        .font(.body.weight(.medium))
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.primary)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.hairline, lineWidth: 1)
                )
                .accessibilityHint("不登录也能使用，配对对象只在本机")

                if let errorText {
                    Text(errorText)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                Text("登录只用于把你的角色记在账号里，我们不会读取你的姓名或邮箱。")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)

                HStack(spacing: 4) {
                    Button("用户协议") { showAgreement = true }
                    Text("·").foregroundStyle(.tertiary)
                    Button("隐私政策") { showPrivacy = true }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 18)
        }
        .background(Theme.pageBackground.ignoresSafeArea())
        .overlay(alignment: .top) {
            if busy {
                ProgressView().padding(.top, 8)
            }
        }
        .sheet(isPresented: $showAgreement) { LegalSheet(kind: .agreement) }
        .sheet(isPresented: $showPrivacy) { LegalSheet(kind: .privacy) }
    }

    @Environment(\.colorScheme) private var colorScheme

    // MARK: - Apple 登录回调

    private func handle(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            guard let cred = auth.credential as? ASAuthorizationAppleIDCredential else {
                errorText = "登录没有完成，请再试一次。"
                return
            }
            busy = true
            errorText = nil
            let token = cred.identityToken.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            let name = cred.fullName?.givenName
            Task {
                await app.signInWithApple(credentialUserID: cred.user,
                                          identityToken: token,
                                          name: name)
                busy = false
                Haptics.success()
            }

        case .failure(let err):
            if let e = err as? ASAuthorizationError, e.code == .canceled { return }
            errorText = "Apple 登录失败：\(err.localizedDescription)"
        }
    }
}

private struct FeatureRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .regular))
                .foregroundStyle(Theme.accent)
                .frame(width: 28, alignment: .center)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Apple 登录 nonce（防重放）：请求里塞 SHA256 值，服务端用明文重新算一次比对。
enum AppleNonce {
    /// 最近一次的明文 nonce（POST 给服务端做校验）
    private(set) static var raw: String = ""

    static func makeHashed(length: Int = 32) -> String {
        let chars = Array("0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-._")
        raw = String((0..<length).map { _ in chars.randomElement()! })
        let digest = SHA256.hash(data: Data(raw.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

