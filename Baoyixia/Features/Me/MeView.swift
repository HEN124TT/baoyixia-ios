//
//  MeView.swift
//  抱一下 · iOS
//
//  首页右上「我的」：账号、退出登录、删除账号数据、条款、版本。
//  与安卓「我的」入口一一对应，只是返回键走苹果左上角。
//

import SwiftUI

struct MeView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var legal: LegalSheet.Kind?
    @State private var confirmDelete = false
    @State private var confirmSignOut = false

    private var versionText: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v)（\(b)）"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: "person.crop.circle")
                            .font(.system(size: 34, weight: .light))
                            .foregroundStyle(Theme.accent)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(app.account.isEmpty ? "已登录" : app.account)
                                .font(.subheadline.weight(.medium))
                            Text("一个人的账号，只用来记住你")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("账号")
                }

                Section {
                    Button("用户协议") { legal = .agreement }
                    Button("隐私政策") { legal = .privacy }
                } header: {
                    Text("条款")
                }

                Section {
                    Button(role: .destructive) {
                        confirmSignOut = true
                    } label: {
                        Text("退出登录")
                    }
                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        Text("删除我的账号数据")
                    }
                } header: {
                    Text("数据")
                } footer: {
                    Text("退出只退出这台手机；删除会同时注销服务端会话与配对记录，删完不可恢复。")
                }

                Section {
                    LabeledContent("开发者", value: Docs.company)
                    LabeledContent("备案号", value: Docs.icp)
                    LabeledContent("版本", value: versionText)
                    LabeledContent("联系邮箱", value: Docs.contact)
                } header: {
                    Text("关于")
                }
            }
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(item: $legal) { kind in LegalSheet(kind: kind) }
            .confirmationDialog("退出登录？", isPresented: $confirmSignOut, titleVisibility: .visible) {
                Button("退出", role: .destructive) {
                    app.signOut()
                    dismiss()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("退出后需要重新用 Apple 或手机号登录。")
            }
            .confirmationDialog("删除账号数据？", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("删除", role: .destructive) {
                    Defaults.mySkin = nil
                    Defaults.myPet = nil
                    Defaults.appleSub = nil
                    app.signOut()
                    dismiss()
                }
                Button("先不删", role: .cancel) {}
            } message: {
                Text("会清掉登录状态、角色、宠物和服务端配对记录，不保留任何互动内容。")
            }
        }
    }
}
