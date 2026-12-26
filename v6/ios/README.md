# QRREC V6 原生离线接收端（iOS）

V6 的整个接收核心（页面、Worker、RaptorQ/ZXing WASM）已打包进 App 的
`Resources/Web`；App 启动后在 `127.0.0.1` 上起一个本地 HTTP 服务，用
WKWebView 加载并完成摄像头采集。**运行时不需要互联网，也不访问 GitHub Pages。**

- 输入码流：V6 标准 QR + RaptorQ（与 `v6/send` 配套，不兼容 V5/V5.1）
- 系统要求：iOS/iPadOS 16.0+
- 设备家族：iPhone + iPad（本次为通用 App）
- 文件完成后的下载链接由 WKWebView 交给原生保存到 App 的 Documents，
  随后弹出系统分享面板
- App 运行期间屏幕常亮

## 构建

GitHub Actions 工作流：[`build-v6-ios.yml`](../../.github/workflows/build-v6-ios.yml)。
手动触发或推送 `v6/ios/**` 后会构建 `OpticalReceiverV6-unsigned.ipa`
（未签名、arm64），并使用 `macos-26-intel` 运行器避免 arm64 构建机排队。

也可以在有 Xcode 的 Mac 上直接打开
`OpticalReceiverV6.xcodeproj`，设置自己的 Development Team 后连接真机运行。

## 安装与签名

和 V5.1 相同：未签名 IPA 用 Sideloadly 配合 Apple ID 签名后安装到设备。
免费 Apple ID 的签名约 7 天到期；到期后重新签同一个 IPA 即可。若不想重签，
需要付费 Apple Developer Program，或把 App 上架/通过 TestFlight 分发。

## 发送端

发送端仍是网页：可以先用线上/已缓存的 V6 页面（`/send/`），之后传输本身
完全靠屏幕与摄像头，不走网络。需要从零离线准备发送端时，可以改用本地
静态服务器托管 `release/web-receiver/v6`。
