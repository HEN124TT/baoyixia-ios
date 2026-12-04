//
//  API.swift
//  抱一下 · iOS
//
//  服务端只有一件事要它做：把 Apple 登录换成本系统的 token，然后做真人对匹配。
//  所有请求都「可失败」：连不上服务端时，App 退化成「本机模式」（配对对象本地随机），
//  这样 App Store 审核和没网的场景都不会白屏。
//

import Foundation

enum APIConfig {
    /// 默认走线上服务端；可在「关于」里改（内测用）
    static let defaultBase = "https://baoyixia.renmax.com"
}

struct AppleLoginResponse: Decodable {
    let ok: Bool
    let token: String
    let uid: String?
}

struct JoinResponse: Decodable {
    let ok: Bool
    let scene: Int?
    let partner: String?
    let caption: String?
}

final class API {
    static let shared = API()

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 8
        cfg.timeoutIntervalForResource = 12
        cfg.waitsForConnectivity = false
        return URLSession(configuration: cfg)
    }()

    private var base: String { Defaults.serverBase }

    // MARK: - Apple 登录

    func appleLogin(identityToken: String, nickname: String?) async throws -> AppleLoginResponse {
        guard !identityToken.isEmpty else { throw APIError.notLoggedIn }
        let body: [String: Any] = [
            "identityToken": identityToken,
            "nonce": AppleNonce.raw,
            "nickname": nickname ?? ""
        ]
        return try await post("/api/apple-login", body: body)
    }

    // MARK: - 配对

    func join(token: String, skin: String, kind: String) async throws -> JoinResponse {
        let body: [String: Any] = ["token": token, "skin": skin, "kind": kind]
        return try await post("/api/join", body: body)
    }

    func poll(token: String) async throws -> JoinResponse {
        var comps = URLComponents(string: base + "/api/poll")
        comps?.queryItems = [URLQueryItem(name: "token", value: token)]
        guard let url = comps?.url else { throw APIError.badURL }
        let (data, _) = try await session.data(from: url)
        return try JSONDecoder().decode(JoinResponse.self, from: data)
    }

    func leave(token: String) async {
        _ = try? await post("/api/leave", body: ["token": token]) as JoinResponse?
    }

    // MARK: - 通用 POST

    private func post<T: Decodable>(_ path: String, body: [String: Any]) async throws -> T {
        guard let url = URL(string: base + path) else { throw APIError.badURL }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw APIError.http((resp as? HTTPURLResponse)?.statusCode ?? -1)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

enum APIError: LocalizedError {
    case badURL
    case notLoggedIn
    case http(Int)

    var errorDescription: String? {
        switch self {
        case .badURL: return "服务端地址不正确"
        case .notLoggedIn: return "还没有登录"
        case .http(let code): return "服务端返回 \(code)"
        }
    }
}
