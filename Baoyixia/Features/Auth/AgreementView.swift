//
//  AgreementView.swift
//  抱一下 · iOS
//
//  首启协议页：把「用户协议 + 隐私政策」摊开给用户看，勾选后才能继续。
//  按 Guideline 5.1.1 / 5.1.2：必须让用户明确同意，且不能一拒绝就退出 App。
//

import SwiftUI

struct AgreementView: View {
    @EnvironmentObject private var app: AppState
    @State private var checked = false
    @State private var refused = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                InfinityMark()
                    .frame(width: 72, height: 44)
                Text("抱一下")
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                Text("开始之前，先把这两份东西看清楚")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 20)
            .padding(.bottom, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    group(title: "用户协议", sections: Docs.agreement)
                    Divider()
                    group(title: "隐私政策", sections: Docs.privacy)
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Theme.card)
                )
                .padding(.horizontal, 16)
            }
            .scrollBounceBehavior(.basedOnSize)

            VStack(spacing: 10) {
                Button {
                    checked.toggle()
                    refused = false
                    Haptics.tap()
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 20, weight: .regular))
                            .foregroundStyle(checked ? Theme.accent : Color.secondary)
                        Text("我已阅读并同意《用户协议》与《隐私政策》")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("我已阅读并同意用户协议与隐私政策")
                .accessibilityValue(checked ? "已勾选" : "未勾选")

                Button {
                    guard checked else {
                        refused = true
                        Haptics.heavy()
                        return
                    }
                    Haptics.success()
                    app.acceptAgreement()
                } label: {
                    Text("同意并继续")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 14))
                .tint(Theme.accent)
                .opacity(checked ? 1 : 0.55)

                if refused {
                    Text("没有勾选就没法继续。你可以先把上面两份看完，再回来勾。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 14)
            .animation(.easeInOut(duration: 0.2), value: refused)
        }
        .background(Theme.pageBackground.ignoresSafeArea())
    }

    private func group(title: String, sections: [Docs.Section]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.headline)
            ForEach(Array(sections.enumerated()), id: \.offset) { _, s in
                VStack(alignment: .leading, spacing: 4) {
                    Text(s.title)
                        .font(.footnote.weight(.semibold))
                    Text(s.body)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineSpacing(2.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
