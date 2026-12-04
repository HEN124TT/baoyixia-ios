//
//  AppState.swift
//  抱一下 · iOS
//
//  全局状态：登录态、自己的角色、配对对象、当前场景。
//  登录只走 Sign in with Apple，不做注册；也可以「先随便逛逛」进游客态。
//

import Foundation
import SwiftUI
import UIKit

/// 一组可选角色（上排女生 / 下排男生 / 特殊角色）
struct Skin: Identifiable, Hashable {
    let id: String          // 资源名，如 "f1"
    let name: String        // 展示名
    let isSpecial: Bool

    var image: UIImage? { UIImage(named: id) }
}

@MainActor
final class AppState: ObservableObject {

    // MARK: - 生命周期

    @Published var isReady = false
    /// 还没有身份（既没登录、也没选游客）→ 显示登录页
    @Published var needsSignIn = true

    // MARK: - 身份

    @Published var isGuest = false
    @Published var userID: String = ""
    @Published var displayName: String = ""
    @Published var token: String = ""

    // MARK: - 选择

    @Published var mySkin: Skin = Skin(id: "f8", name: "她", isSpecial: false)

    /// 上排：女生；下排：男生；特殊角色从 bottom 里换
    let topRow: [Skin] = [
        Skin(id: "f1", name: "护士", isSpecial: false),
        Skin(id: "f2", name: "围裙", isSpecial: false),
        Skin(id: "f3", name: "眼镜", isSpecial: false),
        Skin(id: "f4", name: "绿裙", isSpecial: false),
        Skin(id: "f5", name: "头巾", isSpecial: false),
        Skin(id: "f6", name: "卫衣", isSpecial: false),
        Skin(id: "f7", name: "灰裙", isSpecial: false),
        Skin(id: "f8", name: "校服", isSpecial: false),
        Skin(id: "f9", name: "紫马尾", isSpecial: false)
    ]

    let bottomRow: [Skin] = [
        Skin(id: "m1", name: "橙夹克", isSpecial: false),
        Skin(id: "m2", name: "厨师", isSpecial: false),
        Skin(id: "m3", name: "黑发", isSpecial: false),
        Skin(id: "m4", name: "马甲", isSpecial: false),
        Skin(id: "m5", name: "白大褂", isSpecial: false),
        Skin(id: "m6", name: "花衬衫", isSpecial: false),
        Skin(id: "m7", name: "白衬衫", isSpecial: false),
        Skin(id: "m8", name: "外套", isSpecial: false),
        Skin(id: "m9", name: "灰毛衣", isSpecial: false),
        Skin(id: "myst", name: "神秘人", isSpecial: true)
    ]

    // MARK: - 当前一次拥抱

    @Published var currentScene: Int = 0
    @Published var partnerSkin: Skin = Skin(id: "m8", name: "他", isSpecial: false)

    // MARK: - 启动

    func bootstrap() async {
        // 恢复上次的身份（Keychain 里只存一个随机 uid，不存任何隐私）
        if let saved = IdentityStore.load() {
            userID = saved
            isGuest = true
            needsSignIn = Defaults.guestChosen ? false : true
        }
        // 首次进入给一个自己被选中的默认角色
        if let savedSkin = Defaults.mySkin, let s = allSkins.first(where: { $0.id == savedSkin }) {
            mySkin = s
        }
        try? await Task.sleep(nanoseconds: 420_000_000)   // 让 Splash 有一帧存在感
        isReady = true
    }

    var allSkins: [Skin] { topRow + bottomRow }

    // MARK: - 登录 / 游客

    func signInWithApple(credentialUserID: String, identityToken: String, name: String?) async {
        let uid = credentialUserID
        userID = uid
        displayName = name ?? ""
        needsSignIn = false
        isGuest = false
        Defaults.guestChosen = true
        IdentityStore.save(uid)

        // 服务端可达就把 token 换回来；不可达也不挡住使用（本机模式）
        if let resp = try? await API.shared.appleLogin(identityToken: identityToken, nickname: name) {
            token = resp.token
        }
        AudioPlayer.shared.startBGMMenu()
    }

    func continueAsGuest() {
        if userID.isEmpty {
            userID = UUID().uuidString
            IdentityStore.save(userID)
        }
        isGuest = true
        needsSignIn = false
        Defaults.guestChosen = true
        AudioPlayer.shared.startBGMMenu()
    }

    func signOut() {
        IdentityStore.clear()
        userID = ""
        displayName = ""
        token = ""
        isGuest = false
        needsSignIn = true
        Defaults.guestChosen = false
    }

    // MARK: - 选择角色

    func select(_ skin: Skin) {
        guard skin.id != mySkin.id else { return }
        mySkin = skin
        Defaults.mySkin = skin.id
        Haptics.tap()
    }

    // MARK: - 开始一次拥抱

    /// 选一个配对对象：排除自己；神秘人出现概率低（约 8%）
    func pickPartner() -> Skin {
        if Bool.random(probability: 0.08), let myst = bottomRow.first(where: { $0.isSpecial }) {
            return myst
        }
        let pool = allSkins.filter { $0.id != mySkin.id && !$0.isSpecial }
        return pool.randomElement() ?? bottomRow[0]
    }

    func beginHug() {
        currentScene = SceneTable.randomScene()
        partnerSkin = pickPartner()
        AudioPlayer.shared.startBGMScene()
    }

    func nextHug() {
        currentScene = SceneTable.randomScene()
        partnerSkin = pickPartner()
    }
}

extension Bool {
    static func random(probability: Double) -> Bool {
        Double.random(in: 0..<1) < probability
    }
}

// MARK: - 轻量本地存储（不放任何隐私）

enum Defaults {
    private static let d = UserDefaults.standard

    static var guestChosen: Bool {
        get { d.bool(forKey: "bx.guestChosen") }
        set { d.set(newValue, forKey: "bx.guestChosen") }
    }

    static var mySkin: String? {
        get { d.string(forKey: "bx.mySkin") }
        set { d.set(newValue, forKey: "bx.mySkin") }
    }

    static var serverBase: String {
        get { d.string(forKey: "bx.server") ?? APIConfig.defaultBase }
        set { d.set(newValue, forKey: "bx.server") }
    }
}

/// 身份只存一个随机 id（游客态用），不涉及姓名/手机号/邮箱
enum IdentityStore {
    private static let key = "bx.uid"

    static func save(_ uid: String) { UserDefaults.standard.set(uid, forKey: key) }
    static func load() -> String? { UserDefaults.standard.string(forKey: key) }
    static func clear() { UserDefaults.standard.removeObject(forKey: key) }
}

enum Haptics {
    static func tap() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        #endif
    }
    static func success() {
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }
}
