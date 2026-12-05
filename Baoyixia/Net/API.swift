//
//  API.swift
//  抱一下 · iOS
//
//  首版不依赖服务端：这里的接口只在「登录换 token」时试一下，
//  任何失败都被忽略，App 照常进本机模式。地址与安卓端保持一致（同一台 ECS）。
//

import Foundation

enum APIConfig {
    static let defaultBase = "https://renmazuo.top/byx"
}

struct AppleLoginResponse: Decodable {
    let ok: Bool
    let token: String
    let uid: String?
}

final class API {
    static let shared = API()

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 6
        cfg.timeoutIntervalForResource = 10
        cfg.waitsForConnectivity = false
        return URLSession(configuration: cfg)
    }()

    private var base: String { Defaults.serverBase }

    func appleLogin(identityToken: String, nickname: String?) async throws -> AppleLoginResponse {
        guard !identityToken.isEmpty else { throw APIError.notLoggedIn }
        let body: [String: Any] = [
            "identityToken": identityToken,
            "nonce": AppleNonce.raw,
            "nickname": nickname ?? ""
        ]
        return try await post("/api/apple-login", body: body)
    }

    /// 删除账号数据（隐私页调用；服务端不可达时也至少把本机数据清干净）
    func forget(token: String) async {
        let _: OkResponse? = try? await post("/api/forget", body: ["token": token])
    }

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

struct OkResponse: Decodable {
    let ok: Bool?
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
