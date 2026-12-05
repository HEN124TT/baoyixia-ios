//
//  SayGuard.swift
//  抱一下 · iOS
//
//  「递一句话」的本机闸门（与安卓 SayGuard.java、服务端 sayFilter 三处同规则）。
//  只能写一句、20 字以内，不许带联系方式/辱骂/低俗/违法内容。
//  返回 nil 表示通过，返回字符串表示拒绝原因（直接显示给用户）。
//

import Foundation

enum SayGuard {

    static let maxLength = 20

    static func check(_ raw: String) -> String? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return "还没写呢。" }
        if text.count > maxLength { return "最多 \(maxLength) 个字。" }

        let lower = normalized(text)

        // 1. 任何英文字母（用来拼微信号/QQ 号）
        for scalar in lower.unicodeScalars where CharacterSet.asciiLetters.contains(scalar) {
            return "这里不能留英文或号码。"
        }

        // 2. @ 一律不行
        if lower.contains("@") { return "这里不能留联系方式。" }

        // 3. 数字累计 ≥ 3 个（单个数字、一两个数字没关系）
        let digitCount = lower.unicodeScalars.filter { CharacterSet.decimalDigits.contains($0) }.count
        if digitCount >= 3 { return "号码就别留了。" }

        // 4. 中文数字 ≥ 5 个（防「幺三八零零」这种绕法）
        let cnNums = Set("零一二三四五六七八九十百千万两")
        let cnCount = lower.filter { cnNums.contains($0) }.count
        if cnCount >= 5 { return "号码就别留了。" }

        // 5. 同一个字连续 ≥ 6 次（刷屏）
        var run = 1
        var prev: Character? = nil
        for ch in lower {
            if ch == prev { run += 1 } else { run = 1 }
            if run >= 6 { return "别刷屏。" }
            prev = ch
        }

        // 6. 拉人 / 联系方式话术
        let contactWords = ["微信", "wechat", "vx", "薇信", "威信", "qq", "扣扣", "加我", "加个", "私聊",
                            "私我", "电话", "手机号", "号码", "扫码", "二维码", "群", "关注", "抖音",
                            "快手", "ins", "instagram", "telegram", "电报", "约", "见面", "地址",
                            "住址", "学校", "公司", "定位"]
        for w in contactWords where lower.contains(w) {
            // 「约」太常见（约好、约在），单独放行常见组合
            if w == "约" && (lower.contains("约好") || lower.contains("约在") || lower.contains("大约")) { continue }
            return "这里不能留联系方式或约见面。"
        }

        // 7. 辱骂 / 低俗
        let rudeWords = ["傻逼", "傻b", "煞笔", "智障", "脑残", "去死", "你妈", "尼玛", "草泥马", "操你",
                         "滚蛋", "贱", "婊", "骚", "约炮", "一夜情", "裸", "性交", "做爱", "黄片",
                         "鸡巴", "阴道", "奶子", "强奸", "迷奸"]
        for w in rudeWords where lower.contains(w) {
            return "这句话不太合适，换一句吧。"
        }

        // 8. 违法 / 自伤
        let dangerWords = ["自杀", "想死", "不想活", "割腕", "跳楼", "安眠药", "毒品", "冰毒", "大麻",
                           "赌博", "博彩", "贷款", "刷单", "兼职", "代练", "出售", "买卖", "枪支", "刀"]
        for w in dangerWords where lower.contains(w) {
            return "这句话不太合适，换一句吧。"
        }

        return nil
    }

    /// 全角转半角 + 小写，防「ＱＱ」「ｖｘ」这类绕过
    private static func normalized(_ s: String) -> String {
        let full = "０１２３４５６７８９ＡＢＣＤＥＦＧＨＩＪＫＬＭＮＯＰＱＲＳＴＵＶＷＸＹＺａｂｃｄｅｆｇｈｉｊｋｌｍｎｏｐｑｒｓｔｕｖｗｘｙｚ＠"
        let half = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz@"
        var out = ""
        let map = Dictionary(uniqueKeysWithValues: zip(full, half))
        for ch in s {
            if let m = map[ch] { out.append(m) } else { out.append(ch) }
        }
        return out.lowercased()
    }
}

extension CharacterSet {
    static let asciiLetters = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")
}
