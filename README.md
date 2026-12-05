# 抱一下 · iOS

陌生人的一次性拥抱。这是 **苹果（iOS）版**，与安卓版同一产品、同一套美术素材，交互按安卓 1.0.22 的口径对齐。

- Bundle ID：`top.renmazuo.baoyixia-ios`
- 最低系统：iOS 17.0（仅 iPhone 竖屏）
- 框架：Swift 5 + SwiftUI + CoreGraphics（无第三方依赖）
- 登录：**Sign in with Apple**，不做注册；也可以「先随便逛逛」
- 内购：无。广告：无。订阅：无。
- 首版运行方式：**本机模式**（配对对象、场景、宠物都在本机随机），断网／审核环境都能完整走完

---

## 一、首启流程

```
启动 → 首启协议（用户协议 + 隐私政策，勾选同意）
     → 登录（Apple / 游客）
     → 首页（你自己 + 宠物 + 一颗「抱一下」+「一起玩」）
     → 选角色（两行横滑：她 / 他 / 神秘人）
     → 选宠物（七只，一格一格；顶上它会说「带上我，我也想抱抱」）
     → 拥抱页（场景 + 顶部旁白 + 中间「递一句话」+ 右下「松开」+ 点画面拍一拍 + 摇一摇）
     →「一起玩」（一屏一把伞，右上「先走了」，点几下会说「（做完了。）」再淡出）
```

设置里只有：用户协议、隐私政策、删除我的账号数据、开发者、备案号、版本。没有账号中心、没有头像、没有通知。

---

## 二、目录

```
Baoyixia/
├─ project.yml                     # 工程定义（XcodeGen，唯一真源；.xcodeproj 不入库）
├─ ExportOptions.plist             # 导出配置（填 Team ID 后用）
├─ .github/workflows/ios.yml       # macOS 云编译（未签名 ipa / 可选签名直传）
├─ Baoyixia/
│  ├─ App/
│  │  ├─ BaoyixiaApp.swift         # 入口 + 首启路由 + Splash
│  │  └─ AppState.swift            # 全局状态、角色/宠物表、场景、本机存储
│  ├─ Features/
│  │  ├─ Auth/AgreementView.swift  # 首启协议页（勾选 + 同意并继续）
│  │  ├─ Auth/SignInView.swift     # Sign in with Apple + 游客 + 协议入口
│  │  ├─ Home/HomeView.swift       # 首页：自己 + 宠物 + 两个入口
│  │  ├─ Pick/PickView.swift       # 两步：选角色 / 选宠物
│  │  ├─ Hug/HugScreen.swift       # 拥抱页（旁白、递一句话、松开、摇一摇）
│  │  ├─ Hug/HugCanvas.swift       # 画布包装
│  │  ├─ Coop/CoopScreen.swift     # 一起玩（伞）
│  │  ├─ Docs/Docs.swift           # 协议与隐私全文（三处共用）
│  │  ├─ Docs/LegalView.swift      # 协议展示组件
│  │  ├─ Safety/SayGuard.swift     # 递一句话的本机闸门
│  │  └─ Settings/SettingsView.swift
│  ├─ Engine/
│  │  ├─ CanvasView.swift          # 绘图引擎（对应安卓 HugView）
│  │  ├─ SceneTable.swift          # 104 幕：背景 + 旁白 + 姿态
│  │  └─ Theme.swift               # 配色与卡片
│  ├─ Audio/AudioPlayer.swift      # 16 首 BGM，随机不重复
│  ├─ Net/API.swift                # 只在 Apple 登录换 token 时试一下，失败不影响使用
│  └─ Resources/
│     ├─ Assets.xcassets           # 110 个图片集 + AppIcon（1024、无 alpha）
│     ├─ audio/                    # synth1..16.wav + q1..q6.wav
│     ├─ PrivacyInfo.xcprivacy
│     └─ Baoyixia.entitlements     # Sign in with Apple
```

`SceneTable.swift` 由 `D:\抱一下\tools\GenSceneTable.py` 从安卓源码生成，改场景请改安卓再重跑，保证两端一致。

---

## 三、出包（没有 Mac 也能出）

### 3.1 有 Mac

```bash
brew install xcodegen
cd Baoyixia
xcodegen generate
open Baoyixia.xcodeproj      # Team 选「丁刚 (Gang Ding)」
```

Xcode → Product → Archive → Distribute App → App Store Connect → Upload。

### 3.2 没有 Mac（GitHub Actions）

1. 在 GitHub 建私有仓库，把本目录推上去（分支 `main`）
2. 自动触发 `.github/workflows/ios.yml`：`macos-15` + `xcodegen` + `xcodebuild archive`（不签名）
3. Artifacts 下载 `Baoyixia-unsigned-ipa`，用 Sideloadly 自签装到手机先玩
4. 要传 TestFlight：仓库 Secrets 配
   `BUILD_CERTIFICATE_BASE64`、`P12_PASSWORD`、`PROVISIONING_PROFILE_BASE64`、
   `ASC_KEY_ID`、`ASC_ISSUER_ID`、`ASC_KEY_BASE64`、`APPLE_TEAM_ID`，
   Variables 里 `ENABLE_SIGNED=true`，手动跑 workflow 的 `signed` job

> 第一次云端编译大概率会暴露几处编译错误（本机是 Windows，没法先跑一遍）。
> 把 Actions 的红色报错整段发回来，按行改掉即可，不用猜。

---

## 四、上架要填的

见 `D:\抱一下\07_文档\苹果上架资料.md`（文案、隐私标签、审核备注、截图规格、提审步骤全在里面）。

要点：

- 名称：抱一下；副标题：和陌生人抱一下
- 分类：生活（Lifestyle），次要：社交
- 年龄分级：12+（含「偶遇陌生人」的社交场景，但不含 UGC 聊天）
- 价格：免费，无内购
- 隐私政策 URL：必填（可先用仓库里的 `privacy.html` 托管）
- 中国区上架需 ICP 备案号：**浙ICP备2026107850号**
- 审核备注：无需登录即可完整体验；登录仅用于把角色记在账号里；首启必须勾选协议

---

## 五、素材规格

1. 立绘：透明底 PNG，脚底贴图片底边；坐姿立绘全部朝右，臀部在脚底上方 38%
2. 背景：760×1350 JPEG，竖屏，铺满裁切
3. 新增角色：改 `AppState.swift` 的 `topRow` / `bottomRow`，并确保有 `<id>.png` 与 `<id>_sit.png`
4. 新增宠物：改 `AppState.swift` 的 `pets`，并确保有 `<id>.png`；画面里会出现它的场景由 `CanvasView.petScenes` 决定
5. AppIcon：1024×1024，**无 alpha**

---

## 六、提审前自检

- [ ] 首启能看到协议全文，不勾选不能进
- [ ] 不登录也能完整走完（选角色 → 抱 → 递一句话 → 松开 → 一起玩）
- [ ] 断网时不出错、不白屏
- [ ] 顶部旁白不压脸、不出屏；「先走了」在浅色雨景里也看得清
- [ ] 128 个角色×104 幕没有人物糊屏、没有横线穿过脸
- [ ] 深色模式不刺眼；动态字体调到最大不重叠
- [ ] 开启「减弱动态效果」后没有摇晃/旋转
- [ ] VoiceOver 能读出旁白与每个按钮
- [ ] 隐私页「删除我的账号数据」点一下真的清干净
- [ ] 设置里能看到备案号与联系邮箱


