# 无 Mac 构建并安装 QRREC V5.1 iOS 到 iPad

这份说明给 **Windows + iPad、没有 Mac** 的情况。思路是：

1. GitHub Actions 的 macOS 机器下载 OpenCV、编译原生 libcimbar、构建 **未签名 IPA**；
2. 你在 Windows 上用 Sideloadly 以 Apple ID 给 IPA 重签名并安装到 iPad；
3. 首次安装后按 iPad 提示打开“开发者模式”并信任证书。

> CI 构建不接触任何 Apple ID 或密码。签名只发生在你本机的 Sideloadly 里。
> 未签名 IPA 适合自用测试；要长期使用或上架，需付费 Apple Developer 账号。

## 0. 准备

- 一个 GitHub 账号
- Windows 电脑、数据线、iPad
- 你的 Apple ID（免费账号也可以）
- Windows 上安装：
  - **Apple Devices**（Microsoft Store，或旧版 iTunes）— 提供 Apple 设备驱动
  - **Sideloadly** — https://sideloadly.io/

## 1. 把项目推送到 GitHub

本地已经初始化好 Git 仓库并完成初始提交（分支 `main`，提交信息
`Import QRREC project with iOS unsigned build workflow`），你只需要：

1. 在 GitHub 上新建一个空仓库（不要勾选初始化 README）；
2. 在项目根目录执行：

```powershell
git remote add origin https://github.com/<你的账号>/<仓库名>.git
git push -u origin main
```

初始提交的作者是占位身份 `QRREC <qrrec@localhost>`。如果想让提交属于你自己，
在推送前先配置并改写作者（把邮箱换成你 GitHub 账号对应的邮箱）：

```powershell
git config user.name "你的名字"
git config user.email "你的邮箱"
git commit --amend --reset-author --no-edit
git push -u origin main
```

`.gitignore` 已经排除了 `build-ios/`、`v5.1/ios/OpticalReceiverV51/Dependencies/` 和 `v5.1/native/build/`，不需要提交这些产物。

私有仓库也可以运行 Actions，但会占用账号的 Actions 分钟数（macOS runner 按倍数计费）；公开仓库免费。

## 2. 运行云端构建

1. 打开 GitHub 仓库页面，进入 **Actions**；
2. 选择左侧的 **Build iOS unsigned IPA (V5.1)**；
3. 点击 **Run workflow**，分支选 `main`，Xcode 版本保持 `latest-stable` 即可运行；
   - 推送时如果改到了 `v5.1/` 或这个工作流文件，Actions 会自动触发一次构建，不必手动点；
   - 如果 `latest-stable` 与工程不兼容，可以在 Run workflow 时把 Xcode 版本改成具体版本号（例如 `26.0`）重试；
4. 等待约 10 分钟（首次需要下载 OpenCV 并编译原生库）；
5. 构建成功后，在该次运行的 **Artifacts** 里下载 `OpticalReceiverV51-unsigned-ipa`，解压得到 `OpticalReceiverV51-unsigned.ipa`。

工作流文件：[`ios-unsigned-ipa.yml`](../.github/workflows/ios-unsigned-ipa.yml)

它会依次执行：

- `v5.1/scripts/prepare_native_ios.sh`（下载 OpenCV 4.11.0 iOS framework、用 CMake 构建 `libqrrec_cimbar.a`）
- `xcodebuild` 编译 `OpticalReceiverV51.app`（`CODE_SIGNING_ALLOWED=NO`，`arm64`、`iphoneos`）
- 打包为 `Payload/OpticalReceiverV51.app` 的未签名 IPA

## 3. 用 Sideloadly 安装到 iPad

1. 连接 iPad，解锁并在弹窗中“信任此电脑”；
2. 打开 Sideloadly，把 `.ipa` 拖进 IPA 区域；
3. 填入你的 Apple ID（密码/双重验证只在你本机的 Sideloadly 里输入）；
4. 点击 **Start**，等待签名和安装；
5. 如果提示需要开发者模式：在 iPad 上打开 **设置 → 隐私与安全性 → 开发者模式**，开启并重启；
6. 重启后进入 **设置 → 通用 → VPN 与设备管理**，信任你的 Apple ID 对应的开发者证书；
7. 回到桌面，打开“光码接收器”，允许相机权限。

### 免费 Apple ID 的限制

- 签名有效期约 **7 天**，到期后重新用 Sideloadly 安装即可（同一个 IPA 可以重复签名，不必重新跑 CI）；
- 有 App 数量和 App ID 的频率限制，安分自用一般够用；
- 免费账号的“个人团队”不能使用某些高级能力；本 App 只用相机和相册，够用。

## 4. 第一次验证时要注意

- 工程部署目标是 **iOS/iPadOS 16.0**。在 iPad 上先确认系统版本：设置 → 通用 → 关于本机 → iPadOS 版本，低于 16 无法安装这个构建。
- 现有 V5.1 工程的 `TARGETED_DEVICE_FAMILY = 1`，也就是**只面向 iPhone**。在 iPad 上它会以 iPhone 兼容模式运行（界面会缩放），但相机传输链路是完整的。先确认它能拍照接收，再决定是否做原生 iPad 适配（改成 `1,2`、适配横屏/分屏布局）。

另外工程里还写着上游的 `DEVELOPMENT_TEAM = 4544M5YQ4U` 和固定 bundle id。工作流用 `CODE_SIGNING_ALLOWED=NO` 绕过了签名，不影响未签名 IPA；如果你以后用自己的 Mac 在 Xcode 里运行，记得在 Signing & Capabilities 里改成自己的 Team。

## 5. 常见问题

| 现象 | 处理 |
| --- | --- |
| Actions 构建失败在 `prepare_native_ios.sh` | 看日志是 Xcode 版本不满足、CMake 缺失还是 OpenCV 下载失败（GitHub 网络问题重跑一次） |
| 构建成功但 IPA 里没有 `.app` | 查看 “Build app unsigned” 步骤日志，确认 `OpticalReceiverV51.app` 生成位置 |
| Sideloadly 报未信任/无法安装 | 先开开发者模式并重启；确认已信任电脑；重新插线 |
| 打开时提示“未受信任的开发者” | 设置 → 通用 → VPN 与设备管理 → 信任证书 |
| 启动后闪退或提示过期 | IPA 签名 7 天到期，重新用 Sideloadly 安装 |
| 首次启动没有相机画面 | 检查是否拒绝了相机权限：设置 → 隐私与安全性 → 相机 → 打开本 App |
| 想装到 iPhone | 同一 IPA 也可以用 Sideloadly 装到 iPhone；触摸/界面按 iPhone 设计，正好匹配 |

## 6. 备选：能借到或租到 Mac 时

直接跑同样的命令，或打开 Xcode 配自己的 Team：

```bash
cd v5.1
bash scripts/prepare_native_ios.sh
cd ios/OpticalReceiverV51
xcodebuild \
  -project OpticalReceiverV51.xcodeproj \
  -target OpticalReceiverV51 \
  -configuration Release \
  -sdk iphoneos -arch arm64 \
  CODE_SIGNING_ALLOWED=NO \
  build
```

然后把生成的 `.app` 放进 `Payload/` 目录压缩成 `.ipa`，再用 Sideloadly 安装。
