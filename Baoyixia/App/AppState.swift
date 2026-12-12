//
//  AppState.swift
//  抱一下 · iOS
//
//  全局状态：协议 → 登录 → 首页 → 选角色/选宠物 → 拥抱 / 合玩。
//  首版按「本机模式」运行：配对对象、场景、宠物都在本机随机出来，
//  不依赖服务端，审核机和离线都能完整走完一整套。
//

import Foundation
import SwiftUI
import UIKit

/// 可选角色
struct Skin: Identifiable, Hashable {
    let id: String          // 资源名，如 "f1"
    let name: String        // 展示名
    let isSpecial: Bool

    var image: UIImage? { UIImage(named: id) }
    var sitImage: UIImage? { UIImage(named: id + "_sit") }
}

/// 可选宠物
struct Pet: Identifiable, Hashable {
    let id: String          // 资源名，如 "cat"
    let name: String

    var image: UIImage? { UIImage(named: id) }

    static let none = Pet(id: "none", name: "不带")
}

/// 当前在哪一屏（用状态机而不是层层 present，返回路径更短，不容易卡住）
enum Stage: Equatable {
    case home
    case prepare
    case guess      // 真人配对后：先猜三题
    case coop       // 一起做件小事
    case words      // 各写半句
    case hug
}

@MainActor
final class AppState: ObservableObject {

    // MARK: - 启动

    @Published var isReady = false
    /// 首启协议页是否已同意
    @Published var agreed = false
    /// 还没有身份（既没登录、也没选游客）→ 显示登录页
    @Published var needsSignIn = true

    // MARK: - 身份

    @Published var isGuest = false
    @Published var userID: String = ""
    /// 账号页展示用：手机号打码，或「Apple 账号」
    @Published var account: String = ""
    /// Apple 登录的稳定标识（只在本机保存，用于下次静默恢复）
    @Published var appleSub: String = ""

    // MARK: - 选择

    @Published var mySkin: Skin = Skin(id: "f8", name: "校服", isSpecial: false)
    @Published var myPet: Pet = Pet.none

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

    let pets: [Pet] = [
        Pet(id: "cat", name: "猫"),
        Pet(id: "dog", name: "狗"),
        Pet(id: "alienpet", name: "小外星人"),
        Pet(id: "robotpet", name: "小机器人"),
        Pet(id: "mouse", name: "小老鼠"),
        Pet(id: "ghost", name: "小鬼"),
        Pet(id: "xueren", name: "雪人")
    ]

    // MARK: - 当前一次拥抱

    /// 真实配对 / 本地陪抱，统一由它管
    let match = MatchEngine()
    /// 正在排队找人
    @Published var matching = false

    @Published var stage: Stage = .home
    @Published var currentScene: Int = 0
    @Published var partnerSkin: Skin = Skin(id: "m8", name: "外套", isSpecial: false)
    @Published var partnerPet: Pet = Pet.none
    /// 本次抱完写下的那一句（只有本方，本机模式不会有人回）
    @Published var myWord: String = ""

    var allSkins: [Skin] { topRow + bottomRow }

    // MARK: - 启动

    func bootstrap() async {
        agreed = Defaults.agreed
        // 只有服务端签发的 token 才算登录态
        if let token = Defaults.token, !token.isEmpty {
            userID = token
            account = Defaults.account ?? ""
            appleSub = Defaults.appleSub ?? ""
            needsSignIn = false
        }
        if let savedSkin = Defaults.mySkin, let s = allSkins.first(where: { $0.id == savedSkin }) {
            mySkin = s
        }
        if let savedPet = Defaults.myPet {
            myPet = pets.first(where: { $0.id == savedPet }) ?? Pet.none
        }
        try? await Task.sleep(nanoseconds: 420_000_000)   // 让 Splash 有一帧存在感
        isReady = true
        #if DEBUG
        applyDebugStageIfNeeded()                          // 仅模拟器出截图用，Release 包里不存在
        #endif
    }

    #if DEBUG
    /// 截图机专用：`-byxStage prepare|home|hug|coop` 直接跳到指定页，跳过协议与登录。
    private func applyDebugStageIfNeeded() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-byxStage"), i + 1 < args.count else { return }
        if args.contains("-byxNoAudio") { AudioPlayer.shared.muteForScreenshots() }
        agreed = true
        Defaults.agreed = true
        needsSignIn = false
        Defaults.guestChosen = true
        if userID.isEmpty { userID = "preview" }
        switch args[i + 1] {
        case "home": stage = .home
        case "prepare": stage = .prepare
        case "guess": stage = .guess
        case "coop": stage = .coop
        case "words": stage = .words
        case "hug": startHug()
        default: break
        }
    }
    #endif

    // MARK: - 协议

    func acceptAgreement() {
        agreed = true
        Defaults.agreed = true
    }

    // MARK: - 登录 / 游客

    // MARK: - 登录 / 退出

    /// 登录成功后统一入口：短信验证码与 Apple 登录都走这里
    func signIn(_ session: API.Session) {
        userID = session.token
        account = session.account
        isGuest = false
        needsSignIn = false
        Defaults.token = session.token
        Defaults.account = session.account
        if session.isNew { Haptics.success() } else { Haptics.success() }
        AudioPlayer.shared.startBGMMenu()
    }

    func rememberAppleSub(_ sub: String) {
        appleSub = sub
        Defaults.appleSub = sub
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

    /// 退出登录：注销服务端 token，再清本机
    func signOut() {
        let token = userID
        Task.detached { await API.shared.forget(token: token) }
        Defaults.token = nil
        Defaults.account = nil
        Defaults.guestChosen = false
        IdentityStore.clear()
        userID = ""
        account = ""
        isGuest = false
        needsSignIn = true
        stage = .home
    }

    // MARK: - 选择

    func select(_ skin: Skin) {
        guard skin.id != mySkin.id else { return }
        mySkin = skin
        Defaults.mySkin = skin.id
        Haptics.tap()
    }

    func selectPet(_ pet: Pet) {
        myPet = pet
        Defaults.myPet = pet.id
        Haptics.tap()
    }

    // MARK: - 选配对对象

    /// 排除自己；神秘人出现概率低（约 8%）
    func pickPartner() -> Skin {
        if Bool.random(probability: 0.08), let myst = bottomRow.first(where: { $0.isSpecial }) {
            return myst
        }
        let pool = allSkins.filter { $0.id != mySkin.id && !$0.isSpecial }
        return pool.randomElement() ?? bottomRow[0]
    }

    func pickPartnerPet() -> Pet {
        guard Bool.random(probability: 0.35) else { return Pet.none }
        return pets.randomElement() ?? Pet.none
    }

    // MARK: - 开始

    /// 点「去抱」→ 进队排真人；约 8.4 秒没人自动切本地陪抱伙伴
    func startMatching() {
        guard !matching else { return }
        matching = true
        match.begin(token: userID, skin: mySkin.id, pet: myPet.id) { [weak self] in
            guard let self else { return ("m8", "none") }
            let p = self.pickPartner()
            let pet = self.pickPartnerPet()
            return (p.id, pet.id)
        } matched: { [weak self] isReal in
            guard let self else { return }
            self.matching = false
            if isReal {
                // 真人：与安卓同一条路——先猜三题，再一起做件小事，最后才抱
                self.stage = .guess
                AudioPlayer.shared.startBGMScene()
            } else {
                // 本地陪抱伙伴：直接抱，不进猜题与协作（安卓同款）
                self.startHug(realPartner: false)
            }
        }
    }

    /// 猜完 / 跳过猜题 → 一起做件小事
    func startCoop() {
        stage = .coop
        AudioPlayer.shared.startBGMScene()
    }

    /// 服务端派到「各写半句」这一幕
    func startWords() {
        stage = .words
        AudioPlayer.shared.startBGMScene()
    }

    /// 猜题里点「直接抱 →」：跳过协作，直接进拥抱
    func skipGuessToHug() {
        startHug(realPartner: true)
    }

    func cancelMatching() {
        matching = false
        match.cancel()
    }

    /// 开始拥抱。realPartner=true 时用服务端给的对手，否则用本地随机
    func startHug(realPartner: Bool = false) {
        currentScene = SceneTable.randomScene()
        if let sid = match.partnerSkinID, let s = allSkins.first(where: { $0.id == sid }) {
            partnerSkin = s
        } else if !realPartner {
            partnerSkin = pickPartner()
        }
        if let pid = match.partnerPetID {
            partnerPet = pets.first(where: { $0.id == pid }) ?? Pet.none
        } else if !realPartner {
            partnerPet = pickPartnerPet()
        }
        myWord = ""
        stage = .hug
        AudioPlayer.shared.startBGMScene()
    }

    func endHug() {
        match.leave()
        stage = .home
        AudioPlayer.shared.startBGMMenu()
    }

    /// 返回上一屏：对齐安卓系统返回。拥抱 / 合玩 / 猜题 / 各写半句 → 首页；选角色 → 首页。
    func goBack() {
        switch stage {
        case .home:
            break
        case .prepare:
            stage = .home
            AudioPlayer.shared.startBGMMenu()
        case .hug:
            endHug()
        case .guess, .coop, .words:
            endHug()
        }
    }

    func nextHug() {
        currentScene = SceneTable.randomScene()
        partnerSkin = pickPartner()
        partnerPet = pickPartnerPet()
        myWord = ""
    }

    /// 换一幕（拥抱页摇一摇、点画面都会用）
    func rerollSceneOnly() {
        currentScene = SceneTable.randomScene()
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

    static var agreed: Bool {
        get { d.bool(forKey: "bx.agreed") }
        set { d.set(newValue, forKey: "bx.agreed") }
    }

    static var guestChosen: Bool {
        get { d.bool(forKey: "bx.guestChosen") }
        set { d.set(newValue, forKey: "bx.guestChosen") }
    }

    static var mySkin: String? {
        get { d.string(forKey: "bx.mySkin") }
        set { d.set(newValue, forKey: "bx.mySkin") }
    }

    static var myPet: String? {
        get { d.string(forKey: "bx.myPet") }
        set { d.set(newValue, forKey: "bx.myPet") }
    }

    static var serverBase: String {
        get { d.string(forKey: "bx.server") ?? APIConfig.defaultBase }
        set { d.set(newValue, forKey: "bx.server") }
    }

    /// 服务端会话 token：有它才算登录，退出即清
    static var token: String? {
        get { d.string(forKey: "bx.token") }
        set { d.set(newValue, forKey: "bx.token") }
    }

    static var account: String? {
        get { d.string(forKey: "bx.account") }
        set { d.set(newValue, forKey: "bx.account") }
    }

    static var appleSub: String? {
        get { d.string(forKey: "bx.appleSub") }
        set { d.set(newValue, forKey: "bx.appleSub") }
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
    static func heavy() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        #endif
    }
}
