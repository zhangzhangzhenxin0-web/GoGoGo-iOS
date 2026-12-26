# GoGoGo iOS 版 · 选点助手

一个完整的 **Xcode 工程**（不是源码散文件、不是网页），基于开源项目影梭 / GoGoGo（ZCShou，GPL-3.0）的功能与交互，用 **Swift + SwiftUI + MapKit** 重写。

双击 `GoGoGo.xcodeproj` 就能在 Xcode 里打开、选设备、按 ▶️ 运行。

---

## 一、这个 App 能做什么

| 功能 | 状态 |
|---|---|
| 地图选点（准星居中，拖动即定位） | ✅ |
| 标准图 / 卫星图切换 | ✅ |
| 三种坐标实时互转（GCJ02 / WGS84 / BD09） | ✅ 点整行复制 |
| 四向按 30 米微调 | ✅ |
| 收藏 / 最近记录（本地存储，可左滑删除） | ✅ |
| 输入坐标跳转（可选坐标系） | ✅ |
| 读取本机 GPS 并居中 | ✅ |
| 深色 UI + 自定义应用图标 | ✅ |
| **修改系统定位** | ❌ 见下 |

> **关于「修改系统定位」**：iOS 不向第三方 App 开放这个能力（安卓有「选择模拟位置应用」的开发者开关，iOS 没有对应机制）。所以本 App 的定位是「选点 + 取坐标」：坐标取出来后，安卓端交给影梭执行，iPhone 端交给电脑上的爱思助手 / iAnyGo 执行。这不是代码没写完，而是苹果的系统限制。

---

## 二、怎么打开和编译

### 路线 A：自己有 Mac（最直接）

1. Mac 上装 **Xcode**（App Store 免费）。
2. 双击本目录的 `GoGoGo.xcodeproj`。
3. 左上角选中 `GoGoGo` scheme，右侧设备选你的 iPhone。
4. 点 ▶️ 运行。
5. 第一次运行会报签名错误 —— 点工程 → `Signing & Capabilities` → `Team` 选你的 Apple ID（没有就 `Add an Account` 登录），Bundle Identifier 改成唯一的，比如 `com.你的名字.gogogo`。
6. 手机上会出现「不受信任的开发者」提示：设置 → 通用 → VPN与设备管理 → 信任你的账号。

免费 Apple ID 签名 **7 天有效**，到期重新点一次运行即可；付费开发者账号（688 元/年）是 1 年。

### 路线 B：没有 Mac，用 GitHub 云端 Mac（免费）

工程里已经放好 `.github/workflows/ios-build.yml`：

1. 在 GitHub 建一个空仓库，把本目录**全部文件**（含 `.github` 文件夹）推上去。
2. 打开仓库的 `Actions` 页 → 选 `Build iOS App` → `Run workflow`。
3. 等 3～5 分钟，页面底部 `Artifacts` 里下载 `GoGoGo-unsigned-ipa`，解压得到 `GoGoGo-unsigned.ipa`。
4. 这个 ipa 是**未签名**的，还要在 Windows 上用 **Sideloadly** 或 **AltStore** 配合你的 Apple ID 自签一次，才能真正装进 iPhone。

GitHub 的 macOS 机器对公开仓库免费、私有仓库每月有免费额度，个人用完全够。

### 路线 C：iPad 上的 Swift Playgrounds

把 `GoGoGo/` 里的 5 个 `.swift` 文件拷进 Swift Playgrounds 的新 App 项目（需要 iPad），可以直接在 iPad 上运行调试，不用 Mac。功能调试没问题，但做不出分发给别人的安装包。

---

## 三、目录结构

```
GoGoGo-iOS/
├── GoGoGo.xcodeproj/                  ← 双击这个打开
│   ├── project.pbxproj
│   └── xcshareddata/xcschemes/GoGoGo.xcscheme
├── GoGoGo/
│   ├── GoGoGoiOSApp.swift             程序入口
│   ├── ContentView.swift              全部界面
│   ├── Coord.swift                    坐标系换算（WGS84/GCJ02/BD09）
│   ├── Store.swift                    收藏与历史（UserDefaults）
│   ├── Locator.swift                  本机定位（CoreLocation）
│   ├── Info.plist                     定位权限说明等
│   └── Assets.xcassets/
│       └── AppIcon.appiconset/        1024×1024 图标
├── .github/workflows/ios-build.yml    云端出 ipa
├── project.yml                        XcodeGen 备份路线
└── README.md
```

---

## 四、代码可靠性说明

这套工程是在 **Windows 上写出来的，没有经过 Xcode 编译验证**（Windows 装不了 Xcode）。用到的都是稳定 API：`Map`、`MKCoordinateRegion`、`UIPasteboard`、`CoreLocation`、`UserDefaults`。

如果 Xcode 报错，大概率是这三类，改法都简单：

| 报错 | 原因 | 改法 |
|---|---|---|
| `onChange(of:perform:)` 歧义 / 过期 | iOS 17 换了新签名 | 闭包改成 `{ _ in ... }`，或加 `initial:` 参数 |
| `Map(coordinateRegion:)` 过期警告 | iOS 17 推荐 `MapCameraPosition` | 只是警告，不影响运行 |
| 签名 / Team 报错 | 没选开发团队 | `Signing & Capabilities` 里选 Team |

把报错原文发我，我逐条改。

---

## 五、坐标系提醒

| 坐标系 | 谁在用 |
|---|---|
| GCJ02 | 高德、腾讯、Apple 地图（中国境内） |
| WGS84 | GPS 芯片原始输出 |
| BD09 | 百度系，含影梭 / GoGoGo |

三者互相差几百米。粘贴到影梭或爱思助手后，如果位置偏了一条街，换另一个坐标系再试一次。

---

## 六、许可

功能与交互参考 ZCShou/GoGoGo（GPL-3.0），本工程为独立重写。若二次分发请同样遵循 GPL-3.0，并注明原项目出处。
