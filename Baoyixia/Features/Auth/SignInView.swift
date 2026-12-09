//
//  SignInView.swift
//  抱一下 · iOS
//
//  首屏：不需要注册或登录，游客身份直接开始。
//  选择与记录只保存在本机；不收集姓名、手机号、邮箱、通讯录。
//

import SwiftUI

struct SignInView: View {
    @EnvironmentObject private var app: AppState
    @State private var legal: LegalSheet.Kind?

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
                Button {
                    app.continueAsGuest()
                    Haptics.success()
                } label: {
                    Text("开始使用")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 16))
                .tint(Theme.accent)
                .accessibilityHint("不注册、不填资料，选择只存在本机")

                Text("不注册、不登录也能完整使用；角色和宠物只保存在这台手机上。")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)

                HStack(spacing: 4) {
                    Button("用户协议") { legal = .agreement }
                    Text("·").foregroundStyle(.tertiary)
                    Button("隐私政策") { legal = .privacy }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 18)
        }
        .background(Theme.pageBackground.ignoresSafeArea())
        .sheet(item: $legal) { kind in LegalSheet(kind: kind) }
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
