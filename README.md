# 抱一下 · iOS

陌生人一次性拥抱配对的治愈系 App。这是 **苹果（iOS）版** 工程，与安卓版同一产品、同一套美术素材。

- Bundle ID：`com.renmax.baoyixia`
- 最低系统：iOS 17.0
- 语言/框架：Swift 5.9 + SwiftUI + CoreGraphics（无第三方依赖）
- 登录：**Sign in with Apple**，不做注册；也支持「先随便逛逛」的游客态
- 内购：无。广告：无。

---

## 一、工程怎么来

工程文件（`.xcodeproj`）**不入库**，由 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 从 `project.yml` 生成。
这样不会有 pbxproj 冲突，谁 clone 下来都能一键得到一致的工程。

```bash
brew install xcodegen
cd Baoyixia
xcodegen generate        # 产出 Baoyixia.xcodeproj
open Baoyixia.xcodeproj
```

> 本机是 Windows 时无法编译 iOS；用仓库自带的 GitHub Actions 在 macOS runner 上编译，见第三节。

---

## 二、目录

```
Baoyixia/
├─ project.yml                     # 工程定义（唯一真源）
├─ ExportOptions.plist             # 签名导出配置（上传 App Store 用）
├─ .github/workflows/ios.yml       # 云端 macOS 编译 + 可选上传 TestFlight
├─ Baoyixia/
│  ├─ App/
│  │  ├─ BaoyixiaApp.swift         # 入口、根视图、启动页
│  │  └─ AppState.swift            # 全局状态、角色表、本地存储
│  ├─ Features/
│  │  ├─ Auth/SignInView.swift     # Sign in with Apple + 游客入口
│  │  ├─ Pick/PickView.swift       # 两行横滑选人
│  │  └─ Hug/
│  │     ├─ HugScreen.swift        # 拥抱页（文字/按钮/结束遮罩）
│  │     └─ HugCanvas.swift        # 画布包装
│  ├─ Engine/
│  │  ├─ CanvasView.swift          # 绘图引擎（对应安卓 HugView）
│  │  ├─ SceneTable.swift          # 104 幕：背景 + 旁白 + 姿态（自动生成）
│  │  └─ Theme.swift               # 配色与通用卡片
│  ├─ Audio/AudioPlayer.swift      # 16 首 BGM 随机不重复
│  ├─ Net/API.swift                # 服务端接口（可失败 → 本机模式）
│  └─ Resources/
│     ├─ Assets.xcassets           # 110 个图片集 + AppIcon + AccentColor
│     ├─ audio/                    # synth1..16.wav + q1..q6.wav
│     ├─ PrivacyInfo.xcprivacy
│     └─ Baoyixia.entitlements     # Sign in with Apple
```

`SceneTable.swift` 由 `D:\抱一下\tools\GenSceneTable.py` 从安卓源码解析生成（背景映射 / 旁白 / 姿态参数），
改场景请改安卓的 `HugView.bgFile` 和 `MainActivity.testCaption`，然后重跑脚本，保证两端一致。

---

## 三、在没有 Mac 的情况下出包（GitHub Actions）

推到 GitHub 后，Actions 会自动在 `macos-15` 上编译，产出 **未签名 ipa**（Artifact 里下载）：

```
Actions → iOS Build → 最新一次运行 → Artifacts → Baoyixia-unsigned-ipa
```

未签名包需要用你自己的 Apple ID 自签后装到手机，两种常见做法：

1. **Sideloadly**（Windows 可用）：拖入 ipa → 填 Apple ID → 开始，7 天有效（免费账号）
2. **Apple Configurator / Xcode**（有 Mac）：用免费个人 Team 直接 Run 到真机

要上 App Store，必须走签名流程（下一节）。

---

## 四、签名与上架（有 Mac 或配好 Secrets）

### 4.1 本地（有 Mac）
1. Xcode → Target → Signing & Capabilities → Team 选 **丁刚 (Gang Ding)**，Bundle ID 用 `com.renmax.baoyixia`
2. 确认 Capability 里 **Sign in with Apple** 已勾选（entitlements 已写好）
3. Product → Archive → Distribute App → App Store Connect → Upload

### 4.2 云端（无 Mac，配 Secrets 后）
在仓库 Settings → Secrets 配好：

| Secret | 内容 |
| --- | --- |
| `BUILD_CERTIFICATE_BASE64` | 开发者证书 .p12 的 base64 |
| `P12_PASSWORD` | .p12 密码 |
| `PROVISIONING_PROFILE_BASE64` | .mobileprovision 的 base64 |
| `ASC_KEY_ID` / `ASC_ISSUER_ID` / `ASC_KEY_BASE64` | App Store Connect API Key |
| `APPLE_TEAM_ID` | 10 位 Team ID |

再把仓库 Variables 里的 `ENABLE_SIGNED` 设为 `true`，手动触发 workflow 的 `signed` job。

### 4.3 App Store Connect 要填的
- 名称：抱一下
- 副标题：和陌生人抱一下
- 分类：生活（Lifestyle）/ 次要：社交
- 年龄分级：4+（无用户生成内容、无聊天）
- 隐私政策 URL：必填
- **中国区上架需 ICP 备案号：浙ICP备2026107850号**
- 审核备注：说明「无需登录即可完整体验；登录仅用于跨设备保留角色」

---

## 五、服务端

iOS 只调三个接口（`Net/API.swift`）：

| 接口 | 作用 |
| --- | --- |
| `POST /api/apple-login` | 用 Apple `identityToken` 换本系统 token（验签 RS256，aud = com.renmax.baoyixia） |
| `POST /api/join` | 进配对池 |
| `GET /api/poll` | 轮询配对结果 |

服务端实现见 `D:\抱一下\05_服务端\server\server.js`，`/api/apple-login` 的 Node 示例：

```js
const { createRemoteJWKSet, jwtVerify } = require('jose');
const JWKS = createRemoteJWKSet(new URL('https://appleid.apple.com/auth/keys'));

app.post('/api/apple-login', async (req, res) => {
  const { identityToken, nonce } = req.body;
  const { payload } = await jwtVerify(identityToken, JWKS, {
    issuer: 'https://appleid.apple.com',
    audience: 'com.renmax.baoyixia',
  });
  // payload.nonce 应等于 sha256(nonce) 的十六进制
  const uid = payload.sub;
  const token = sign({ uid }, SECRET);
  res.json({ ok: true, token, uid });
});
```

服务端连不上时 App 不报错，直接进「本机模式」（配对对象本地随机），所以审核环境也能完整体验。

---

## 六、改了美术素材怎么办

1. 替换 `Baoyixia/Resources/Assets.xcassets/<name>.imageset/<name>.png`
2. 立绘要求：**透明底**，脚底贴图片底边；坐姿立绘全部**朝右**，臀部在脚底上方 38%
3. 背景：760×1350 JPEG，竖屏，铺满裁切
4. 新增角色：改 `AppState.swift` 里的 `topRow` / `bottomRow`，并确保有 `<id>.png`（和 `<id>_sit.png`）

---

## 七、验收清单（每次提审前）

- [ ] 真机能进、能选人、能抱、能换一幕、能结束
- [ ] 关掉网络也能走完一整套（本机模式）
- [ ] 深色模式不刺眼、文字对比够
- [ ] 动态字体调到最大，顶部旁白不压脸
- [ ] 开启「减弱动态效果」后没有旋转/抖动
- [ ] VoiceOver 能读出旁白和每个按钮
- [ ] 音量键、静音开关行为正常；被电话打断后能恢复
- [ ] AppIcon 无 alpha、1024×1024
