//
//  API.swift
//  抱一下 · iOS
//
//  1.1 起为纯本机游客模式：不做登录、不换 token、不向服务端上报身份。
//  这里只保留预留的本地配置入口；当前版本不发起业务请求。
//

import Foundation

enum APIConfig {
    static let defaultBase = "https://renmazuo.top/byx"
}

final class API {
    static let shared = API()
    private init() {}
}
