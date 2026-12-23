//
//  Profile.swift
//  抱一下 · iOS
//
//  安卓 1.0.26 的本地档案：账号、形象、宠物与四条状态、宠粮、积分、PK、签到、改名卡。
//  字段名与语义与 MainActivity.java 一一对应，只是换成本地持久化。
//

import Foundation
import SwiftUI
import UIKit

// MARK: - 形象与宠物定义（照抄 ROW_F / ROW_M / pets）

struct SkinDef: Identifiable, Hashable {
    let id: String
    let side: String       // "f" / "m"
    var name: String { PetLexicon.skinLabel(id) }
    var image: UIImage? { UIImage(named: id) }
}

struct PetDef: Identifiable, Hashable {
    let id: String
    var label: String { PetLexicon.petLabel(id) }
    var image: UIImage? { UIImage(named: id) }
}

enum PetLexicon {

    /// 安卓 ROW_F（女生排，含神秘人与三个 NPC 形象）
    static let rowF = ["myst", "f1", "f2", "f3", "f4", "f5", "f6", "f7", "f8", "f9",
                       "angry", "c1", "c2", "c3", "c4", "c8"]
    /// 安卓 ROW_M（男生排）
    static let rowM = ["myst", "m1", "m2", "m3", "m4", "m5", "m6", "m7", "m8", "m9",
                       "boss", "c5", "c6", "c7"]

    /// 安卓 pets 顺序（挑宠物页 16 格，最后是不带）
    static let petIDs = ["dog", "cat", "ghost", "alienpet", "robotpet",
                         "mouse", "powerbank", "pencilcase", "thermos", "earbuds", "slipper",
                         "football", "basketball", "hairdryer", "phone", "none"]

    static func skinLabel(_ id: String) -> String {
        switch id {
        case "f1": return "护士"
        case "f2": return "围裙"
        case "f3": return "眼镜"
        case "f4": return "绿裙"
        case "f5": return "头巾"
        case "f6": return "卫衣"
        case "f7": return "灰裙"
        case "f8": return "校服"
        case "f9": return "紫马尾"
        case "m1": return "橙夹克"
        case "m2": return "厨师"
        case "m3": return "黑发"
        case "m4": return "马甲"
        case "m5": return "白大褂"
        case "m6": return "花衬衫"
        case "m7": return "白衬衫"
        case "m8": return "外套"
        case "m9": return "灰毛衣"
        case "myst": return "神秘人"
        case "angry": return "生气的她"
        case "boss": return "他"
        case "c1": return "她"
        case "c2": return "她"
        case "c3": return "她"
        case "c4": return "她"
        case "c5": return "他"
        case "c6": return "他"
        case "c7": return "他"
        case "c8": return "她"
        default: return id
        }
    }

    /// 安卓 petLabel()
    static func petLabel(_ id: String) -> String {
        switch id {
        case "", "none": return "没带宠物"
        case "dog": return "小狗"
        case "cat": return "小猫"
        case "ghost": return "小幽灵"
        case "alienpet": return "外星人"
        case "robotpet": return "小机器人"
        case "mouse": return "小老鼠"
        case "powerbank": return "充电宝"
        case "pencilcase": return "笔袋"
        case "thermos": return "保温杯"
        case "earbuds": return "耳机"
        case "slipper": return "拖鞋"
        case "football": return "足球"
        case "basketball": return "篮球"
        case "hairdryer": return "吹风机"
        case "phone": return "手机"
        default: return id
        }
    }

    /// 宠物台词（安卓 baseLinesFor 的身份化短句，按宠物分组的精简版）
    static func lines(for pet: String) -> [String] {
        switch pet {
        case "dog":
            return ["它把下巴搁在你鞋上。", "它尾巴扫了一下，又扫了一下。", "它鼻子湿湿的，凑过来闻你。"]
        case "cat":
            return ["它绕着你转了一圈。", "它用头顶了顶你的手心。", "它眯着眼，尾巴尖轻轻动。"]
        case "ghost":
            return ["它飘在你旁边，安安静静的。", "它轻轻碰了碰你，凉凉的。", "它在墙上晃了一下，又回来了。"]
        case "alienpet":
            return ["它歪着头看你，天线闪了一下。", "它发出很轻的一声咕咕。", "它试着用两根手指碰你。"]
        case "robotpet":
            return ["它亮起一圈暖光。", "它咔哒咔哒挪了两步，靠在你腿边。", "它屏幕上出现一个笑。"]
        case "mouse":
            return ["它从袖口探出半个脑袋。", "它抱着你的手指不撒手。", "它吱了一声，缩回去又探出来。"]
        case "powerbank":
            return ["它一直亮着一点电，怕你手机没电。", "它把最后一格电让给你。", "它有点烫，但还在撑。"]
        case "pencilcase":
            return ["它把自己拉链拉开，给你看它的笔。", "它滚了滚，停在你手边。", "它说：写点什么吧。"]
        case "thermos":
            return ["它还是温的。", "它把最热的那口留给你。", "它被你握住，慢慢凉下来。"]
        case "earbuds":
            return ["它放了一首歌，声音很小。", "它塞住一边，留一边给你听外面。", "它轻轻震了一下，像在打拍子。"]
        case "slipper":
            return ["它歪在门口，等你回来。", "它被你踢了一下，也不生气。", "它一直在地上，接住你的脚。"]
        case "football":
            return ["它滚到脚边，等你踢一脚。", "它在墙角停了很久。", "它身上有草的味道。"]
        case "basketball":
            return ["它弹了两下，又安静了。", "它靠在墙边，等你拍它。", "它说：投一个吧。"]
        case "hairdryer":
            return ["它吹出一股暖风。", "它嗡嗡响了两声，像在应你。", "它把头发吹得乱七八糟。"]
        case "phone":
            return ["它屏幕亮了一下，又暗下去。", "它一直开着静音。", "它存着你没发出去的那条消息。"]
        default:
            return ["它安安静静地陪着你。", "它靠过来一点。", "它没说话，但一直在。"]
        }
    }
}

// MARK: - 本地档案（对应安卓 SharedPreferences）

@MainActor
final class Profile: ObservableObject {

    private let d = UserDefaults.standard

    /// 任何一次保存都会通知外层 AppState 重画
    var relay: (@MainActor () -> Void)?

    // 账号
    @Published var name: String = "抱抱用户"
    @Published var phone: String = ""
    @Published var year: String = ""
    @Published var petName: String = ""

    // 形象与宠物
    @Published var skin: String = "f8"
    @Published var side: String = "f"
    @Published var pet: String = "none"
    /// 是否真的自己选过（第一次登录必须选，不能默认替用户配一个）
    @Published var skinPicked: Bool = false
    @Published var petPicked: Bool = false

    // 宠物状态
    @Published var petFull: Int = 80
    @Published var petMood: Int = 70
    @Published var petEnergy: Int = 60
    @Published var petMeet: Int = 0
    @Published var petWins: Int = 0
    @Published var petLosses: Int = 0
    @Published var petLastSeen: String = ""

    // 材料与积分
    @Published var food: Int = 0
    @Published var points: Int = 0
    @Published var pkToday: Int = 0
    @Published var pkBonus: Int = 0
    @Published var lastPkDate: String = ""

    // 签到
    @Published var checkinMask: Int = 0
    @Published var lastCheckin: String = ""

    // 改名卡
    @Published var renameCard: Int = 0
    @Published var petLastRename: String = ""

    init() { load() }

    // MARK: 读写

    private func load() {
        name = d.string(forKey: "bx.p.name") ?? "抱抱用户"
        phone = d.string(forKey: "bx.p.phone") ?? ""
        year = d.string(forKey: "bx.p.year") ?? ""
        petName = d.string(forKey: "bx.p.petName") ?? ""
        skin = d.string(forKey: "bx.p.skin") ?? "f8"
        side = d.string(forKey: "bx.p.side") ?? "f"
        pet = d.string(forKey: "bx.p.pet") ?? "none"
        skinPicked = d.bool(forKey: "bx.p.skinPicked")
        petPicked = d.bool(forKey: "bx.p.petPicked")
        petFull = d.object(forKey: "bx.p.full") as? Int ?? 80
        petMood = d.object(forKey: "bx.p.mood") as? Int ?? 70
        petEnergy = d.object(forKey: "bx.p.energy") as? Int ?? 60
        petMeet = d.integer(forKey: "bx.p.meet")
        petWins = d.integer(forKey: "bx.p.wins")
        petLosses = d.integer(forKey: "bx.p.losses")
        petLastSeen = d.string(forKey: "bx.p.petLastSeen") ?? ""
        food = d.integer(forKey: "bx.p.food")
        points = d.integer(forKey: "bx.p.points")
        pkToday = d.integer(forKey: "bx.p.pkToday")
        pkBonus = d.integer(forKey: "bx.p.pkBonus")
        lastPkDate = d.string(forKey: "bx.p.lastPkDate") ?? ""
        checkinMask = d.integer(forKey: "bx.p.mask")
        lastCheckin = d.string(forKey: "bx.p.lastCheckin") ?? ""
        renameCard = d.integer(forKey: "bx.p.renameCard")
        petLastRename = d.string(forKey: "bx.p.renameAt") ?? ""
        resetCheckinStreakIfMissed()
        resetDailyIfNeeded()
    }

    func save() {
        d.set(name, forKey: "bx.p.name")
        d.set(phone, forKey: "bx.p.phone")
        d.set(year, forKey: "bx.p.year")
        d.set(petName, forKey: "bx.p.petName")
        d.set(skin, forKey: "bx.p.skin")
        d.set(side, forKey: "bx.p.side")
        d.set(pet, forKey: "bx.p.pet")
        d.set(skinPicked, forKey: "bx.p.skinPicked")
        d.set(petPicked, forKey: "bx.p.petPicked")
        d.set(petFull, forKey: "bx.p.full")
        d.set(petMood, forKey: "bx.p.mood")
        d.set(petEnergy, forKey: "bx.p.energy")
        d.set(petMeet, forKey: "bx.p.meet")
        d.set(petWins, forKey: "bx.p.wins")
        d.set(petLosses, forKey: "bx.p.losses")
        d.set(petLastSeen, forKey: "bx.p.petLastSeen")
        d.set(food, forKey: "bx.p.food")
        d.set(points, forKey: "bx.p.points")
        d.set(pkToday, forKey: "bx.p.pkToday")
        d.set(pkBonus, forKey: "bx.p.pkBonus")
        d.set(lastPkDate, forKey: "bx.p.lastPkDate")
        d.set(checkinMask, forKey: "bx.p.mask")
        d.set(lastCheckin, forKey: "bx.p.lastCheckin")
        d.set(renameCard, forKey: "bx.p.renameCard")
        d.set(petLastRename, forKey: "bx.p.renameAt")
        relay?()
    }

    /// 删除账号时把本机档案全部抹掉（含形象、宠物、签到、积分）
    func wipe() {
        let keys = [
            "bx.p.name", "bx.p.phone", "bx.p.year", "bx.p.petName", "bx.p.skin", "bx.p.side", "bx.p.pet",
            "bx.p.skinPicked", "bx.p.petPicked", "bx.p.full", "bx.p.mood", "bx.p.energy", "bx.p.meet",
            "bx.p.wins", "bx.p.losses", "bx.p.petLastSeen", "bx.p.food", "bx.p.points", "bx.p.pkToday",
            "bx.p.pkBonus", "bx.p.lastPkDate", "bx.p.mask", "bx.p.lastCheckin", "bx.p.renameCard", "bx.p.renameAt"
        ]
        keys.forEach { d.removeObject(forKey: $0) }
        name = "抱抱用户"
        phone = ""
        year = ""
        petName = ""
        skin = "f8"
        side = "f"
        pet = "none"
        skinPicked = false
        petPicked = false
        petFull = 80
        petMood = 70
        petEnergy = 60
        petMeet = 0
        petWins = 0
        petLosses = 0
        petLastSeen = ""
        food = 0
        points = 0
        pkToday = 0
        pkBonus = 0
        lastPkDate = ""
        checkinMask = 0
        lastCheckin = ""
        renameCard = 0
        petLastRename = ""
        relay?()
    }

    // MARK: 日期

    static func dayString(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    var today: String { Self.dayString() }
    var yesterday: String { Self.dayString(Date().addingTimeInterval(-86_400)) }

    // MARK: 宠物

    var hasPet: Bool { !pet.isEmpty && pet != "none" }
    var petDisplayName: String { petName.isEmpty ? PetLexicon.petLabel(pet) : petName }

    func clamp(_ v: Int) -> Int { max(0, min(100, v)) }

    func petAct(full dFull: Int, mood dMood: Int, energy dEnergy: Int) {
        petFull = clamp(petFull + dFull)
        petMood = clamp(petMood + dMood)
        petEnergy = clamp(petEnergy + dEnergy)
        petMeet += 1
        save()
    }

    func petPet() {
        petMood = clamp(petMood + 5)
        petEnergy = clamp(petEnergy - 2)
        petMeet += 1
        save()
    }

    func petStateLine() -> String {
        if petEnergy < 35 { return "💤 它蜷着打呼噜，轻轻打了个哈欠" }
        if petFull < 35 { return "🍚 肚子咕咕叫，它想吃宠粮" }
        if petFull >= 85 { return "😌 吃饱了，趴得很安稳" }
        if petMood >= 85 { return "✨ 它晃着身子，心情很好" }
        if petEnergy < 55 { return "🥱 它有点累，想歇一会儿" }
        return "🐾 它轻轻呼吸，等着陪你玩"
    }

    // MARK: 宠粮

    func takeFood() -> Bool {
        guard food > 0 else { return false }
        food -= 1
        save()
        return true
    }

    func addFood(_ n: Int) {
        food = max(0, food + n)
        save()
    }

    // MARK: 积分 / PK

    func resetDailyIfNeeded() {
        guard lastPkDate != today else { return }
        pkToday = 0
        pkBonus = 0
        lastPkDate = today
        d.set(0, forKey: "bx.p.pkToday")
        d.set(0, forKey: "bx.p.pkBonus")
        d.set(today, forKey: "bx.p.lastPkDate")
    }

    var pkCapacity: Int { 3 + pkBonus }

    func addPoints(_ n: Int) {
        points = max(0, points + n)
        save()
    }

    func spendPoints(_ n: Int) -> Bool {
        guard points >= n else { return false }
        points -= n
        save()
        return true
    }

    // MARK: 签到

    var checkinRewards: [Int] { [2, 3, 1, 3, 2, 4, 5] }
    var signedToday: Bool { lastCheckin == today }

    func resetCheckinStreakIfMissed() {
        var mask = checkinMask
        if mask < 0 || mask > 127 { mask = 0 }
        let missed = !lastCheckin.isEmpty && lastCheckin != today && lastCheckin != yesterday
        if missed { mask = 0 }
        checkinMask = mask
    }

    var nextCheckinDay: Int {
        let bits = checkinMask.nonzeroBitCount
        return min(7, bits + 1)
    }

    /// 返回签到结果文案；今天已领返回 nil
    func claimDaily() -> String? {
        guard !signedToday else { return nil }
        var mask = checkinMask
        if mask == 127 { mask = 0 }
        var day = mask.nonzeroBitCount + 1
        if day > 7 { mask = 0; day = 1 }
        mask |= 1 << (day - 1)
        let qty = checkinRewards[day - 1]
        checkinMask = mask
        lastCheckin = today
        food = max(0, food + qty)
        save()
        return "第 \(day) 天签到：宠粮×\(qty)"
    }

    // MARK: 改名

    func renameCooldownMessage() -> String? {
        guard !petLastRename.isEmpty else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy-MM-dd"
        guard let last = f.date(from: petLastRename) else { return nil }
        let day: TimeInterval = 86_400
        let remain = 30 * day - Date().timeIntervalSince(last)
        guard remain > 0 else { return nil }
        let days = Int((remain / day).rounded(.up))
        return "宠物名字一个月只能改一次，还需约 \(days) 天"
    }

    func validatePetName(_ n: String) -> String? {
        if n.isEmpty { return "名字不能空着" }
        if n.count > 3 { return "最多 3 个汉字" }
        let bad = ["傻", "死", "贱", "操", "妈的", "去死", "滚"]
        if bad.contains(where: { n.contains($0) }) { return "换个名字吧，这个不合适" }
        return nil
    }

    func applyRename(_ n: String) {
        petName = n
        renameCard = max(0, renameCard - 1)
        petLastRename = today
        save()
    }
}



