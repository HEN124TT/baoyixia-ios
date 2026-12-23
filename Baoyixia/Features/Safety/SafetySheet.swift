//
//  SafetySheet.swift
//  抱一下 · iOS
//
//  Guideline 1.2 要求的 UGC 安全出口：举报内容 / 拉黑用户 / 立即移除 / 联系我们。
//  任何互动页（递话、拥抱、猜题、协作）都能呼出这个面板。
//

import SwiftUI
import UIKit

/// 举报 / 拉黑 / 移除内容之后的系统弹窗提示（不依赖当前屏幕的 toast，切换页面后也能看到）
enum Notice {
    @MainActor
    static func show(_ text: String, title: String = "抱一下") {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
            let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else { return }
        var top = root
        while let p = top.presentedViewController { top = p }
        let alert = UIAlertController(title: title, message: text, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "知道了", style: .default))
        top.present(alert, animated: true)
    }
}

@MainActor
struct SafetySheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    /// 当前这一局的配对号（本地陪抱伙伴局可能为空）
    let ticket: String
    /// 外层收尾：清掉这一局并给一句提示
    let onFinish: (String) -> Void

    @State private var showBlockConfirm = false
    @State private var busy = false
    @State private var reportDetail = ""
    @State private var showReportInput = false

    var body: some View {
        ZStack {
            BX.PageBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("安全中心")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(BX.ink)
                        Spacer()
                        Button("关闭") {
                            Haptics.tap()
                            dismiss()
                        }
                        .font(.system(size: 15))
                        .foregroundColor(BX.soft)
                        .buttonStyle(.plain)
                    }

                    Text("我们对不良内容与滥用行为零容忍。遇到让你不舒服的内容或人，可以直接处理：")
                        .font(.system(size: 13))
                        .foregroundColor(BX.soft)
                        .fixedSize(horizontal: false, vertical: true)

                    BX.Card(padding: 16) {
                        VStack(alignment: .leading, spacing: 14) {
                            row(icon: "flag.fill",
                                title: "举报并立即移除内容",
                                sub: "立刻删掉这次互动里的全部内容并结束当前配对；我们会在 24 小时内复核处理。") {
                                reportDetail = ""
                                showReportInput = true
                            }

                            Divider().overlay(BX.border.opacity(0.25))

                            row(icon: "hand.raised.fill",
                                title: "拉黑对方",
                                sub: "立刻结束这次配对，以后永远不再匹配到这个人。") {
                                showBlockConfirm = true
                            }

                            Divider().overlay(BX.border.opacity(0.25))

                            row(icon: "xmark.circle.fill",
                                title: "只移除内容，不举报",
                                sub: "马上结束这次互动并清掉对方递来的内容。") {
                                Task { await API.shared.matchLeave(ticket: ticket) }
                                dismiss()
                                onFinish("已移除内容并结束这次互动")
                            }
                        }
                    }

                    BX.Card(padding: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("联系我们")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(BX.ink)
                            Text("举报邮箱：214197796@qq.com")
                                .font(.system(size: 14))
                                .foregroundColor(BX.ink2)
                            Text("收到举报后，我们会在 24 小时内处理：移除违规内容、封禁违规用户，并回复举报人。")
                                .font(.system(size: 12))
                                .foregroundColor(BX.soft)
                                .fixedSize(horizontal: false, vertical: true)
                            if let url = URL(string: "mailto:214197796@qq.com") {
                                Link("发邮件联系我们", destination: url)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(BX.coralDeep)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Text("社区准则：禁止辱骂、歧视、色情、暴力、广告导流与任何形式的骚扰。违反者会被立即移除内容并永久封禁账号。")
                        .font(.system(size: 12))
                        .foregroundColor(BX.faint)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 22)
                .padding(.top, 24)
                .padding(.bottom, 28)
            }
        }
        .disabled(busy)
        .alert("举报这条内容", isPresented: $showReportInput) {
            TextField("可以补充说明（选填）", text: $reportDetail)
            Button("取消", role: .cancel) { }
            Button("举报并移除") { submitReport() }
        } message: {
            Text("举报后我们会立刻移除这次互动的内容，并在 24 小时内处理。")
        }
        .confirmationDialog("确定拉黑对方？", isPresented: $showBlockConfirm, titleVisibility: .visible) {
            Button("拉黑并结束", role: .destructive) { submitBlock() }
            Button("取消", role: .cancel) { }
        } message: {
            Text("拉黑后你们永远不会再被配对到一起，这次互动的内容也会立刻作废。")
        }
    }

    private func submitReport() {
        busy = true
        let text = String(reportDetail.prefix(200))
        Task {
            _ = await API.shared.report(ticket: ticket,
                                        token: app.userID,
                                        reason: "用户举报：内容/行为不当",
                                        text: text)
            await MainActor.run {
                busy = false
                dismiss()
                onFinish("已举报，内容已立即移除，我们会在 24 小时内处理")
            }
        }
    }

    private func submitBlock() {
        busy = true
        Task {
            _ = await API.shared.block(ticket: ticket, token: app.userID)
            await MainActor.run {
                busy = false
                dismiss()
                onFinish("已拉黑，对方不会再匹配到你")
            }
        }
    }

    private func row(icon: String, title: String, sub: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(BX.coralDeep)
                    .frame(width: 24)
                    .padding(.top, 1)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(BX.ink)
                    Text(sub)
                        .font(.system(size: 12))
                        .foregroundColor(BX.soft)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(BX.faint)
                    .padding(.top, 3)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}