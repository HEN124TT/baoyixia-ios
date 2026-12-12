//
//  PhoneAuthView.swift
//  抱一下 · iOS
//
//  手机号 + 短信验证码登录：与安卓同一套交互
//  · 验证码由用户手动输入，客户端不回填、不读短信
//  · 发送成功后按钮进入 60 秒倒计时，结束后才能重发
//  · 手机号必须是 1 开头的 11 位数字
//

import SwiftUI

struct PhoneAuthView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var phone = ""
    @State private var code = ""
    @State private var seconds = 0
    @State private var sending = false
    @State private var busy = false
    @State private var tip: String?
    @State private var timer: Timer?

    private var phoneOK: Bool { phone.count == 11 && phone.hasPrefix("1") }
    private var codeOK: Bool { code.count == 6 && code.allSatisfy(\.isNumber) }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("用手机号登录")
                    .font(.system(.title2, design: .rounded).weight(.semibold))
                    .padding(.top, 8)

                Text("没注册过会自动注册。一个人一个账号，不收集通讯录、相册和定位。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                field(title: "手机号") {
                    TextField("11 位手机号", text: $phone)
                        .keyboardType(.numberPad)
                        .textContentType(.telephoneNumber)
                        .onChange(of: phone) { _, v in
                            phone = String(v.filter(\.isNumber).prefix(11))
                        }
                }

                field(title: "验证码") {
                    HStack(spacing: 10) {
                        TextField("6 位验证码", text: $code)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .onChange(of: code) { _, v in
                                code = String(v.filter(\.isNumber).prefix(6))
                            }

                        Button {
                            Task { await sendCode() }
                        } label: {
                            Text(seconds > 0 ? "\(seconds)s 后重发" : (sending ? "发送中" : "获取验证码"))
                                .font(.footnote.weight(.medium))
                                .frame(minWidth: 92, minHeight: 38)
                        }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.roundedRectangle(radius: 12))
                        .disabled(!phoneOK || seconds > 0 || sending)
                    }
                }

                if let tip {
                    Text(tip)
                        .font(.footnote)
                        .foregroundStyle(Color(red: 0.78, green: 0.24, blue: 0.20))
                }

                Button {
                    Task { await submit() }
                } label: {
                    Text(busy ? "登录中…" : "登录 / 注册")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 16))
                .tint(Theme.accent)
                .disabled(busy || !phoneOK || !codeOK)

                Spacer(minLength: 0)

                Text("登即表示你已阅读并同意《用户协议》《隐私政策》，且已年满 18 周岁。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 24)
            .background(Theme.pageBackground.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("返回") { dismiss() }
                }
            }
            .onDisappear { timer?.invalidate() }
        }
    }

    @ViewBuilder
    private func field<C: View>(title: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.footnote.weight(.medium)).foregroundStyle(.secondary)
            content()
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(uiColor: .secondarySystemBackground))
                )
        }
    }

    private func sendCode() async {
        tip = nil
        sending = true
        defer { sending = false }
        do {
            try await API.shared.sendCode(phone: phone)
            startCountdown(60)
            tip = "验证码已发送，请手动输入"
        } catch {
            tip = error.localizedDescription
        }
    }

    private func startCountdown(_ total: Int) {
        seconds = total
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
            Task { @MainActor in
                if seconds > 0 { seconds -= 1 }
                if seconds == 0 { t.invalidate() }
            }
        }
    }

    private func submit() async {
        tip = nil
        busy = true
        defer { busy = false }
        do {
            let session = try await API.shared.login(phone: phone, code: code)
            app.signIn(session)
            timer?.invalidate()
            dismiss()
        } catch {
            tip = error.localizedDescription
        }
    }
}
