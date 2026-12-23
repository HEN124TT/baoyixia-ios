//
//  AccountView.swift
//  抱一下 · iOS
//
//  安卓 buildAccount：「‹ 账号」/ 64dp 头像 / 抱抱用户 / 手机号掩码 / 宠物行（改名）/
//  「我的宠物家」/「退出登录」二次确认。
//

import SwiftUI

struct AccountView: View {
    @EnvironmentObject private var app: AppState

    @State private var renaming = false
    @State private var newName = ""
    @State private var showQuit = false
    @State private var showDeleteConfirm = false
    @State private var deleting = false
    @State private var toast: String?
    @State private var alertText: String?

    var body: some View {
        ZStack {
            BX.PageBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    BX.BackLink(title: "账号") { app.go(.home) }

                    VStack(spacing: 0) {
                        if let img = UIImage(named: app.profile.skin) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 64, height: 64)
                                .padding(8)
                                .background(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .fill(BX.c(0xFFFFFF, 0.97))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                                .strokeBorder(BX.c(0xE8BEB0, 0.20), lineWidth: 1)
                                        )
                                )
                        }

                        Text(app.profile.name)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(BX.ink)
                            .padding(.top, 12)
                            .padding(.bottom, 4)

                        Text(app.profile.phone.isEmpty
                             ? (app.appleSub.isEmpty ? "玩家信息" : "Apple 账号登录")
                             : API.mask(app.profile.phone))
                            .font(.system(size: 12.5))
                            .foregroundColor(BX.sub)
                    }
                    .frame(maxWidth: .infinity)

                    // 玩家信息：宠物 / 出生年份 / 积分（形象不显示任何命名，只留头像和「换一个形象」）
                    BX.Card(padding: 16) {
                        VStack(alignment: .leading, spacing: 0) {
                            infoRow("我的宠物", app.profile.hasPet ? app.profile.petDisplayName : "没带宠物")
                            Divider().overlay(BX.border.opacity(0.25)).padding(.vertical, 2)
                            infoRow("出生年份", app.profile.year.isEmpty ? "没填" : app.profile.year)
                            Divider().overlay(BX.border.opacity(0.25)).padding(.vertical, 2)
                            infoRow("我的积分", "\(app.profile.points)")
                        }
                    }
                    .padding(.top, 18)

                    BX.Card(padding: 16) {
                        VStack(alignment: .leading, spacing: 0) {
                            Button {
                                Haptics.tap()
                                app.go(.pickSkin)
                            } label: {
                                Text("换一个形象")
                                    .font(.system(size: 14))
                                    .foregroundColor(BX.ink)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 12)
                            }
                            .buttonStyle(.plain)

                            Divider().overlay(BX.border.opacity(0.25))

                            Button {
                                Haptics.tap()
                                startRename()
                            } label: {
                                Text(petRowText)
                                    .font(.system(size: 14))
                                    .foregroundColor(BX.ink)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 12)
                            }
                            .buttonStyle(.plain)

                            BX.PrimaryButton(title: "我的宠物家") {
                                app.openPetHome()
                            }
                            .padding(.top, 12)
                        }
                    }
                    .padding(.top, 14)

                    BX.GhostButton(title: "换一只宠物") {
                        app.go(.petPick)
                    }
                    .padding(.top, 14)

                    BX.GhostButton(title: "退出登录") {
                        showQuit = true
                    }
                    .padding(.top, 16)

                    // Guideline 5.1.1(v)：App 内直接删除账号（不是停用，是真删）
                    Button {
                        Haptics.tap()
                        showDeleteConfirm = true
                    } label: {
                        Text(deleting ? "正在删除账号…" : "永久删除账号")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(BX.c(0xC0392B))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                Capsule()
                                    .fill(BX.c(0xFFFFFF, 0.70))
                                    .overlay(Capsule().strokeBorder(BX.c(0xC0392B, 0.30), lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(deleting)
                    .padding(.top, 12)

                    Text("举报或投诉：214197796@qq.com　·　我们会在 24 小时内处理")
                        .font(.system(size: 12))
                        .foregroundColor(BX.faint)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 14)
                }
                .padding(.horizontal, 22)
                .padding(.top, 24)
                .padding(.bottom, 24)
            }
        }
        .bxToast($toast)
        .alert("给宠物改名（消耗 1 张改名卡）", isPresented: $renaming) {
            TextField("最多 3 个汉字", text: $newName)
            Button("算了", role: .cancel) { }
            Button("保存") { saveRename() }
        } message: {
            Text("名字 30 天内只能改一次")
        }
        .alert("提示", isPresented: .constant(alertText != nil)) {
            Button("去兑换") { alertText = nil; app.go(.shop) }
            Button("算了", role: .cancel) { alertText = nil }
        } message: {
            Text(alertText ?? "")
        }
        .confirmationDialog("退出后需要重新登录，确定退出？", isPresented: $showQuit, titleVisibility: .visible) {
            Button("退出", role: .destructive) { app.signOut() }
            Button("算了", role: .cancel) { }
        }
        .alert("永久删除账号", isPresented: $showDeleteConfirm) {
            Button("取消", role: .cancel) { }
            Button("永久删除", role: .destructive) { deleteAccountNow() }
        } message: {
            Text("删除后，你的账号、配对记录、聊天内容、宠物与积分等全部数据会被永久清除，无法恢复。此操作不是退出登录。")
        }
    }

    private var petRowText: String {
        guard app.profile.hasPet else { return "我的宠物：没带宠物" }
        return "我的宠物：\(app.profile.petDisplayName)　改名（卡×\(app.profile.renameCard)）"
    }

    private func infoRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
                .font(.system(size: 13.5))
                .foregroundColor(BX.sub)
            Spacer()
            Text(v)
                .font(.system(size: 13.5))
                .foregroundColor(BX.ink)
        }
        .padding(.vertical, 10)
    }

    private func startRename() {
        guard app.profile.hasPet else { toast = "先选一只宠物再来"; return }
        if let cool = app.profile.renameCooldownMessage() { toast = cool; return }
        guard app.profile.renameCard > 0 else {
            alertText = "改名需要消耗 1 张改名卡。当前没有改名卡，要去积分商店兑换吗？"
            return
        }
        newName = app.profile.petName
        renaming = true
    }

    private func deleteAccountNow() {
        guard !deleting else { return }
        deleting = true
        Task {
            let ok = await app.deleteAccount()
            await MainActor.run {
                deleting = false
                if !ok {
                    toast = "删除没成功，检查网络后再试一次"
                }
            }
        }
    }

    private func saveRename() {
        let n = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        if let bad = app.profile.validatePetName(n) { toast = bad; return }
        guard app.profile.renameCard > 0 else { toast = "改名卡不够，先去积分商店兑换"; return }
        app.profile.applyRename(n)
        toast = "名字保存好了，改名卡已消耗 1 张"
    }
}
