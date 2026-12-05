//
//  LegalView.swift
//  抱一下 · iOS
//
//  协议与隐私的展示组件：首启协议页、登录页底部入口、设置里的「协议」「隐私」共用。
//

import SwiftUI

/// 只读的协议正文
struct LegalTextView: View {
    let sections: [Docs.Section]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(Array(sections.enumerated()), id: \.offset) { _, s in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s.title)
                            .font(.subheadline.weight(.semibold))
                        Text(s.body)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(20)
        }
    }
}

/// 弹出的协议 / 隐私页
struct LegalSheet: View {
    enum Kind: String, Identifiable {
        case agreement, privacy
        var id: String { rawValue }
    }
    let kind: Kind

    @Environment(\.dismiss) private var dismiss

    private var title: String { kind == .agreement ? "用户协议" : "隐私政策" }
    private var sections: [Docs.Section] { kind == .agreement ? Docs.agreement : Docs.privacy }

    var body: some View {
        NavigationStack {
            LegalTextView(sections: sections)
                .background(Theme.pageBackground)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完成") { dismiss() }
                    }
                }
        }
    }
}
