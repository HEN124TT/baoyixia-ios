//
//  AppState.swift
//  抱一下 · iOS
//
//  全局状态机，屏幕顺序与安卓 1.0.26 一页不差：
//  协议 → 入口 → 注册 / 登录 → 首页 → 等待 → 猜三题 → 一起做件小事 → 各写半句 →
//  拥抱 → 抱完了；另有 账号 / 宠物家 / 挑宠物 / 每日签到 / 积分商店。
//

import Foundation
import SwiftUI
import UIKit

/// 可选角色（兼容旧页面）
struct Skin: Identifiable, Hashable {
    let id: String
    let name: String
    let isSpecial: Bool

    var image: UIImage? { UIImage(named: id) }
    var sitImage: UIImage? { UIImage(named: id + "_sit") }
}

/// 可选宠物（兼容旧页面）
struct Pet: Identifiable, Hashable {
    let id: String
    let name: String
    var image: UIImage? { UIImage(named: id) }
    static let none = Pet(id: "none", name: "不带")
}

/// 当前在哪一屏
enum Stage: Equatable {
    case agree          // 协议全文（首启门 / 阅读页共用）
    case entry          // 入口：注册账号 / 已有账号登录
    case register       // 注册页
    case login          // 登录页
    case home           // 首页
    case wait           // 正在找人
    case guess          // 先猜三题
    case coop           // 一起做件小事
    case words          // 各写半句
    case hug            // 拥抱
    case after          // 抱完了
    case account        // 账号
    case petHome        // 宠物家
    case petPick        // 挑宠物
    case checkin        // 每日签到
    case shop           // 积分商店
    // 旧路径保留，避免历史页面编译不过（不再被路由）
    case prepare
}

@MainActor
final class AppState: ObservableObject {

    // MARK: - 启动

    @Published var isReady = false
    @Published var agreed = false

    // MARK: - 身份

    @Published var isGuest = false
    @Published var userID: String = ""
    @Published var account: String = ""
    @Published var appleSub: String = ""
    /// 兼容旧页面：false 表示已登录
    @Published var needsSignIn = true

    // MARK: - 档案（安卓同一套字段）

    @Published var profile = Profile()

    // MARK: - 当前一次拥抱

    let match = MatchEngine()
    @Published var matching = false
    @Published var waitNote = "正在找人也抱一下…"

    @Published var stage: Stage = .entry
    @Published var currentScene: Int = 0
    @Published var partnerSkin: Skin = Skin(id: "m8", name: "外套", isSpecial: false)
    @Published var partnerPet: Pet = Pet.none
    @Published var myWord: String = ""

    /// 打开协议页之前在哪一屏
    private var agreeReturn: Stage = .entry

    init() {
        profile.relay = { [weak self] in
            self?.objectWillChange.send()
        }
    }

    // MARK: - 兼容旧页面的形象/宠物视图

    var allSkins: [Skin] {
        (PetLexicon.rowF + PetLexicon.rowM).map {
            Skin(id: $0, name: PetLexicon.skinLabel($0), isSpecial: $0 == "myst")
        }
    }

    var mySkin: Skin {
        Skin(id: profile.skin, name: PetLexicon.skinLabel(profile.skin), isSpecial: profile.skin == "myst")
    }

    var myPet: Pet {
        Pet(id: profile.pet, name: PetLexicon.petLabel(profile.pet))
    }

    let pets: [Pet] = PetLexicon.petIDs.filter { $0 != "none" }.map {
        Pet(id: $0, name: PetLexicon.petLabel($0))
    }

    // MARK: - 启动

    func bootstrap() async {
        agreed = Defaults.agreed
        if let token = Defaults.token, !token.isEmpty {
            userID = token
            account = Defaults.account ?? ""
            appleSub = Defaults.appleSub ?? ""
            needsSignIn = false
        }
        refreshProfile()
        try? await Task.sleep(nanoseconds: 420_000_000)
        isReady = true

        if !agreed {
            stage = .agree
        } else if userID.isEmpty {
            stage = .entry
        } else {
            stage = .home
        }

        #if DEBUG
        applyDebugStageIfNeeded()
        #endif
    }

    func refreshProfile() {
        profile.objectWillChange.send()
    }

    #if DEBUG
    /// 截图机专用：`-byxStage home|register|...` 直接跳到指定页，跳过协议与登录
    private func applyDebugStageIfNeeded() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-byxNoAudio") { AudioPlayer.shared.muteForScreenshots() }
        guard let i = args.firstIndex(of: "-byxStage"), i + 1 < args.count else { return }
        agreed = true
        Defaults.agreed = true
        needsSignIn = false
        Defaults.guestChosen = true
        if userID.isEmpty { userID = "preview" }
        if profile.phone.isEmpty { profile.phone = "13800001234" }
        if !profile.hasPet { profile.pet = "dog" }
        switch args[i + 1] {
        case "agree": stage = .agree; agreed = false
        case "entry": stage = .entry
        case "register": stage = .register
        case "login": stage = .login
        case "home": stage = .home
        case "wait": stage = .wait
        case "guess": stage = .guess
        case "coop": stage = .coop
        case "words": stage = .words
        case "hug": startHug(realPartner: false)
        case "after": myWord = "今天的风很大"; stage = .after
        case "account": stage = .account
        case "petHome": stage = .petHome
        case "petPick": stage = .petPick
        case "checkin": stage = .checkin
        case "shop": stage = .shop
        case "prepare": stage = .prepare
        default: break
        }
    }
    #endif

    // MARK: - 路由

    func go(_ s: Stage) {
        if s == .agree { openAgreement(); return }
        stage = s
        if s == .home { AudioPlayer.shared.startBGMMenu() }
    }

    func openAgreement() {
        if stage != .agree { agreeReturn = stage }
        stage = .agree
    }

    func closeAgreement() {
        stage = agreed ? agreeReturn : .entry
    }

    // MARK: - 协议

    func acceptAgreement() {
        agreed = true
        Defaults.agreed = true
        stage = userID.isEmpty ? .entry : .home
    }

    // MARK: - 登录

    func finishSignIn(_ session: API.Session, phone: String, year: String) {
        userID = session.token
        account = session.account
        isGuest = false
        needsSignIn = false
        Defaults.token = session.token
        Defaults.account = session.account
        profile.phone = phone
        profile.year = year.count == 4 ? year : (year.isEmpty ? profile.year : "2000")
        profile.name = "抱抱用户"
        profile.save()
        Haptics.success()
        AudioPlayer.shared.startBGMMenu()
        stage = .home
    }

    func rememberAppleSub(_ sub: String) {
        appleSub = sub
        Defaults.appleSub = sub
    }

    /// 兼容旧登录页（老 SignInView 仍编译得到）
    func signIn(_ session: API.Session) {
        finishSignIn(session, phone: session.phone, year: "")
    }

    func continueAsGuest() {
        if userID.isEmpty {
            userID = UUID().uuidString
            IdentityStore.save(userID)
        }
        isGuest = true
        needsSignIn = false
        Defaults.guestChosen = true
        stage = .home
        AudioPlayer.shared.startBGMMenu()
    }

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
        stage = .entry
    }

    // MARK: - 形象 / 宠物

    func pickSkin(id: String, side: String) {
        profile.skin = id
        profile.side = side
        profile.save()
        Haptics.tap()
    }

    func pickRandomSkin(side: String) {
        let pool = ["f1", "f2", "f3", "f4", "f5", "f6", "f7", "f8", "f9",
                    "m1", "m2", "m3", "m4", "m5", "m6", "m7", "m8", "m9",
                    "boss", "angry", "c1", "c2", "c3", "c4", "c5", "c6", "c7", "c8"]
        let id = pool.randomElement() ?? "f8"
        profile.skin = id
        profile.side = id.hasPrefix("f") || id == "angry" ? "f" : "m"
        profile.save()
        Haptics.heavy()
    }

    func select(_ skin: Skin) {
        pickSkin(id: skin.id, side: skin.id.hasPrefix("f") ? "f" : "m")
    }

    func selectPet(_ pet: Pet) {
        profile.pet = pet.id
        profile.save()
        Haptics.tap()
    }

    func selectPet(id: String) {
        profile.pet = id
        profile.save()
        Haptics.tap()
    }

    func openPetHome() {
        guard profile.hasPet else {
            stage = .petPick
            return
        }
        profile.petLastSeen = profile.today
        profile.save()
        stage = .petHome
    }

    // MARK: - 配对

    func pickPartner() -> Skin {
        let ids = (PetLexicon.rowF + PetLexicon.rowM).filter { $0 != "myst" && $0 != profile.skin }
        let id = ids.randomElement() ?? "m8"
        return Skin(id: id, name: PetLexicon.skinLabel(id), isSpecial: false)
    }

    func pickPartnerPet() -> Pet {
        guard Bool.random(probability: 0.35) else { return Pet.none }
        let id = PetLexicon.petIDs.filter { $0 != "none" }.randomElement() ?? "cat"
        return Pet(id: id, name: PetLexicon.petLabel(id))
    }

    /// 首页圆按钮：放一下开场，再进等待页
    func playIntro(then action: @escaping () -> Void) {
        AudioPlayer.shared.startBGMScene()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { action() }
    }

    /// 点「抱一下」：进等待页，由 WaitView 触发排队
    func beginHug() {
        waitNote = "正在找人也抱一下…"
        stage = .wait
    }

    func startMatching() {
        guard !matching else { return }
        matching = true
        let fallbackSkin = pickPartner().id
        let fallbackPet = pickPartnerPet().id
        match.begin(token: userID, skin: profile.skin, pet: profile.pet) {
            (fallbackSkin, fallbackPet)
        } matched: { isReal in
            Task { @MainActor in
                self.matching = false
                if isReal {
                    self.stage = .guess
                    AudioPlayer.shared.startBGMScene()
                } else {
                    self.startHug(realPartner: false)
                }
            }
        }
    }

    func startCoop() {
        stage = .coop
        AudioPlayer.shared.startBGMScene()
    }

    func startWords() {
        stage = .words
        AudioPlayer.shared.startBGMScene()
    }

    func skipGuessToHug() {
        startHug(realPartner: true)
    }

    func cancelMatching() {
        matching = false
        match.cancel()
        waitNote = "正在找人也抱一下…"
        stage = .home
    }

    func startHug(realPartner: Bool = false) {
        currentScene = SceneTable.randomScene()
        if let sid = match.partnerSkinID {
            partnerSkin = Skin(id: sid, name: PetLexicon.skinLabel(sid), isSpecial: sid == "myst")
        } else if !realPartner {
            partnerSkin = pickPartner()
        }
        if let pid = match.partnerPetID {
            partnerPet = Pet(id: pid, name: PetLexicon.petLabel(pid))
        } else if !realPartner {
            partnerPet = pickPartnerPet()
        }
        myWord = ""
        stage = .hug
        AudioPlayer.shared.startBGMScene()
    }

    /// 松开 → 抱完了（安卓 buildAfter）
    func endHug() {
        match.leave()
        matching = false
        stage = .after
        AudioPlayer.shared.startBGMMenu()
    }

    func goBack() {
        switch stage {
        case .hug, .guess, .coop, .words:
            endHug()
        case .after, .account, .petPick:
            stage = .home
        case .petHome, .checkin, .shop:
            stage = .petHome
        case .register, .login:
            stage = .entry
        case .agree:
            closeAgreement()
        case .wait:
            cancelMatching()
        default:
            break
        }
    }

    func nextHug() {
        currentScene = SceneTable.randomScene()
        partnerSkin = pickPartner()
        partnerPet = pickPartnerPet()
        myWord = ""
    }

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
