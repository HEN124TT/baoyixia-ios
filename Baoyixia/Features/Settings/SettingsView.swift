//
//  SettingsView.swift
//  抱一下 · iOS
//
//  设置 = 只有必要的东西：协议、隐私、删除数据、备案号、版本。
//  不做账号系统、不做头像、不做通知开关——这个 App 不需要。
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var showAgreement = false
    @State private var showPrivacy = false
    @State private var showDeleteConfirm = false
    @State private var deleted = false

    private var versionText: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v)（\(b)）"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button("用户协议") { showAgreement = true }
                    Button("隐私政策") { showPrivacy = true }
                } header: {
                    Text("条款")
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Text("删除我的账号数据")
                    }
                    if deleted {
                        Text("已删除：本机的角色、宠物、身份标识都清掉了。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("数据")
                } footer: {
                    Text("点一下立刻生效，不需要发邮件申请。删完还能继续玩游客模式。")
                }

                Section {
                    Button(app.isGuest ? "用 Apple 登录" : "退出登录", role: app.isGuest ? nil : .destructive) {
                        if app.isGuest {
                            app.needsSignIn = true
                            dismiss()
                        } else {
                            app.signOut()
                            dismiss()
                        }
                    }
                }

                Section {
                    LabeledContent("开发者", value: Docs.company)
                    LabeledContent("备案号", value: Docs.icp)
                    LabeledContent("版本", value: versionText)
                    LabeledContent("联系邮箱", value: Docs.contact)
                } header: {
                    Text("关于")
                } footer: {
                    Text("抱一下不收集姓名、手机号、邮箱、通讯录、定位与相册。")
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: $showAgreement) {
                LegalSheet(kind: .agreement)
            }
            .sheet(isPresented: $showPrivacy) {
                LegalSheet(kind: .privacy)
            }
            .confirmationDialog("确定删除？", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("删除", role: .destructive) { deleteAll() }
                Button("先不删", role: .cancel) {}
            } message: {
                Text("删掉之后，本机的角色、宠物和身份标识都会没；服务端的 token 也会作废。")
            }
        }
    }

    private func deleteAll() {
        let token = app.token
        Defaults.mySkin = nil
        Defaults.myPet = nil
        Defaults.guestChosen = false
        IdentityStore.clear()
        app.signOut()
        deleted = true
        Haptics.success()

        if !token.isEmpty {
            Task { await API.shared.forget(token: token) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            dismiss()
        }
    }
}
