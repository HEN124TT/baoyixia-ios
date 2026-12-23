//
//  API.swift
//  抱一下 · iOS
//
//  与安卓同一套服务端：https://renmazuo.top/byx
//  ① /api/sms          发短信验证码（服务端同号 60 秒限一次）
//  ② /api/login        手机号 + 验证码换 token
//  ③ /api/auth/apple   Apple 登录换 token（安卓没有，属于允许的登录差异）
//  ④ /api/forget       退出时注销 token 与配对记录
//

import Foundation

enum APIConfig {
    static let defaultBase = "https://renmazuo.top/byx"
}

struct APIError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

final class API {
    static let shared = API()
    private init() {}

    private var base: String { Defaults.serverBase }

    private func send(_ path: String,
                      _ payload: [String: Any],
                      timeout: TimeInterval = 15) async throws -> [String: Any] {
        guard let url = URL(string: base + path) else { throw APIError(message: "服务器地址不对") }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = timeout
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, resp) = try await URLSession.shared.data(for: req)
        let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        if let http = resp as? HTTPURLResponse, http.statusCode >= 400 {
            let msg = (obj["error"] as? String) ?? "网络不太好，再试一次"
            throw APIError(message: msg)
        }
        guard obj["ok"] as? Bool == true else {
            throw APIError(message: (obj["error"] as? String) ?? "网络不太好，再试一次")
        }
        return obj
    }

    // MARK: - 会话

    struct Session {
        let token: String
        let isNew: Bool
        let phone: String        // Apple 登录时为空
        let account: String      // 展示用账号标识（手机号打码 / Apple 账号）
    }

    // MARK: - 短信验证码

    func sendCode(phone: String) async throws {
        _ = try await send("/api/sms", ["phone": phone])
    }

    func login(phone: String, code: String) async throws -> Session {
        let obj = try await send("/api/login", ["phone": phone, "code": code])
        guard let token = obj["token"] as? String else { throw APIError(message: "登录没成功，再试一次") }
        let isNew = (obj["isNew"] as? Bool) ?? false
        return Session(token: token, isNew: isNew, phone: phone, account: API.mask(phone))
    }

    /// Apple 登录：把 Apple 签发的 identityToken 交给服务端验签，通过后才发会话
    func loginWithApple(identityToken: String, sub: String) async throws -> Session {
        let obj = try await send("/api/auth/apple",
                                 ["identityToken": identityToken, "sub": sub, "platform": "ios"])
        guard let token = obj["token"] as? String else { throw APIError(message: "Apple 登录没成功，再试一次") }
        let isNew = (obj["isNew"] as? Bool) ?? false
        return Session(token: token, isNew: isNew, phone: "", account: "Apple 账号")
    }

    func forget(token: String) async {
        _ = try? await send("/api/forget", ["token": token])
    }

    // MARK: - 举报 / 拉黑 / 删除账号（Guideline 1.2 & 5.1.1(v)）

    /// 举报对方内容：服务端记录并在 24 小时内处理，同时立刻作废当前这一局
    @discardableResult
    func report(ticket: String, token: String, reason: String, text: String) async -> Bool {
        let obj = (try? await send("/api/report",
                                   ["ticket": ticket, "token": token, "reason": reason, "text": text])) ?? [:]
        return obj["ok"] as? Bool == true
    }

    /// 拉黑对方：之后永远不会再匹配到这个人，同时立刻结束当前这一局
    @discardableResult
    func block(ticket: String, token: String) async -> Bool {
        let obj = (try? await send("/api/block", ["ticket": ticket, "token": token])) ?? [:]
        return obj["ok"] as? Bool == true
    }

    /// 真正删除账号：服务端抹掉该账号全部登录凭证、配对、拉黑与举报记录
    @discardableResult
    func deleteAccount(token: String) async -> Bool {
        let obj = (try? await send("/api/account/delete", ["token": token])) ?? [:]
        return obj["ok"] as? Bool == true
    }

    static func mask(_ phone: String) -> String {
        guard phone.count == 11 else { return phone }
        return phone.prefix(3) + "****" + phone.suffix(4)
    }

    // MARK: - 配对（与安卓同一套接口）

    private func get(_ path: String, timeout: TimeInterval = 12) async throws -> [String: Any] {
        guard let url = URL(string: base + path) else { throw APIError(message: "服务器地址不对") }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.timeoutInterval = timeout
        let (data, resp) = try await URLSession.shared.data(for: req)
        let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        if let http = resp as? HTTPURLResponse, http.statusCode >= 400 {
            throw APIError(message: (obj["error"] as? String) ?? "网络不太好，再试一次")
        }
        return obj
    }

    /// 进队：返回 ticket / status / partner
    func matchJoin(token: String, skin: String, pet: String) async throws -> [String: Any] {
        try await send("/api/join", ["token": token, "skin": skin, "pet": pet, "legacy": false])
    }

    /// 排队轮询
    func matchPoll(ticket: String) async throws -> [String: Any] {
        try await get("/api/poll?ticket=\(ticket)")
    }

    /// 对面还在不在
    func matchWho(ticket: String) async throws -> [String: Any] {
        try await get("/api/who?ticket=\(ticket)")
    }

    /// 拍一下对方
    func matchTap(ticket: String) async throws {
        _ = try await send("/api/tap", ["ticket": ticket])
    }

    /// 对方拍了我几下
    func matchTaps(ticket: String) async throws -> Int {
        let obj = try await get("/api/tap?ticket=\(ticket)")
        return (obj["theirs"] as? Int) ?? 0
    }

    /// 递一句话，返回对方已写的那半句
    func matchSay(ticket: String, text: String) async throws -> String? {
        let obj = try await send("/api/words", ["ticket": ticket, "text": text])
        return obj["partner"] as? String
    }

    /// 对方递来的话
    func matchWords(ticket: String) async throws -> String? {
        let obj = try await get("/api/words?ticket=\(ticket)")
        return obj["partner"] as? String
    }

    /// 离开这一局
    func matchLeave(ticket: String) async {
        _ = try? await send("/api/leave", ["ticket": ticket])
    }

    // MARK: - 默契三连（猜三题）

    /// 交自己的三个答案；返回对方的三位答案，对方还没交时为 nil
    func matchPick(ticket: String, picks: String) async throws -> String? {
        let obj = try await send("/api/pick", ["ticket": ticket, "picks": picks])
        let p = obj["partner"] as? String
        return (p?.count == 3) ? p : nil
    }

    /// 问对方交了没有
    func matchPickResult(ticket: String) async throws -> String? {
        let obj = try await get("/api/pick?ticket=\(ticket)")
        let p = obj["partner"] as? String
        return (p?.count == 3) ? p : nil
    }

    // MARK: - 一起做件小事（协作同步）

    /// 同步一次位置与按住状态；返回 scene / progress / partner / done
    func coopSync(ticket: String, x: Double = 0.5, down: Bool = false) async throws -> [String: Any] {
        try await send("/api/csync", ["ticket": ticket, "x": x, "down": down])
    }
}
