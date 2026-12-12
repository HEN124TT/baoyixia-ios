//
//  AgreementView.swift
//  抱一下 · iOS
//
//  安卓 buildAgreeGate：「抱一下」/「用户协议 · 隐私政策」/ 一张卡里的两份全文 /
//  「删除我的账号数据」/ 勾选 /「同意并继续」/「暂不同意」。
//  已同意过时（从注册页点进来）自动变成阅读页：底部只有「返回」。
//

import SwiftUI

struct AgreementView: View {
    @EnvironmentObject private var app: AppState
    @State private var checked = false
    @State private var refuseHint = false
    @State private var confirmDelete = false
    @State private var toast: String?

    private var readingOnly: Bool { app.agreed }

    var body: some View {
        ZStack {
            BX.PageBackground()

            VStack(spacing: 0) {
                Text("抱一下")
                    .font(.system(size: 26, weight: .bold))
                    .kerning(2)
                    .foregroundColor(BX.ink)
                    .padding(.top, 28)

                Text("用户协议 · 隐私政策")
                    .font(.system(size: 11.5))
                    .foregroundColor(BX.sub)
                    .padding(.top, 4)
                    .padding(.bottom, 12)

                ScrollView(showsIndicators: false) {
                    BX.Card(padding: 16) {
                        VStack(alignment: .leading, spacing: 16) {
                            terms(title: "用户协议", sections: Docs.agreement)
                            Divider().overlay(BX.cardStroke)
                            terms(title: "隐私政策", sections: Docs.privacy)

                            Button {
                                confirmDelete = true
                            } label: {
                                Text("删除我的账号数据")
                                    .font(.system(size: 11.5))
                                    .foregroundColor(BX.accentInk)
                                    .padding(.top, 16)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }

                VStack(spacing: 0) {
                    if !readingOnly {
                        Button {
                            checked.toggle()
                            refuseHint = false
                            Haptics.tap()
                        } label: {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: checked ? "checkmark.square.fill" : "square")
                                    .font(.system(size: 18))
                                    .foregroundColor(checked ? BX.coral : BX.faint)
                                Text("我已阅读并同意《用户协议》与《隐私政策》")
                                    .font(.system(size: 12.5))
                                    .foregroundColor(BX.ink2)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                    }

                    if refuseHint {
                        Text("先勾选同意，再继续")
                            .font(.system(size: 12))
                            .foregroundColor(BX.accentInk)
                            .padding(.bottom, 6)
                    }

                    if readingOnly {
                        BX.PrimaryButton(title: "返回") { app.closeAgreement() }
                    } else {
                        BX.PrimaryButton(title: "同意并继续") {
                            guard checked else {
                                refuseHint = true
                                Haptics.heavy()
                                return
                            }
                            Haptics.success()
                            app.acceptAgreement()
                        }
                        BX.GhostButton(title: "暂不同意") {
                            refuseHint = true
                        }
                        .padding(.top, 10)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
        .bxToast($toast)
        .confirmationDialog("删除后无法恢复，确认删除？", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                app.signOut()
                toast = "已删除"
            }
            Button("算了", role: .cancel) { }
        }
    }

    private func terms(title: String, sections: [Docs.Section]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(BX.body)
            ForEach(Array(sections.enumerated()), id: \.offset) { _, s in
                VStack(alignment: .leading, spacing: 3) {
                    Text(s.title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(BX.body)
                    Text(s.body)
                        .font(.system(size: 12))
                        .foregroundColor(BX.ink2)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
