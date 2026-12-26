# V6 网页版离线使用

V6 的接收端和发送端都是网页，构建时由 `scripts/generate_v6_sw.mjs` 生成一个
precache Service Worker（`sw.js`），把页面、Worker 和 WASM 全部缓存到浏览器里。

## 地址

- 接收端（iPad Safari）：https://a1258333681.github.io/qrrec-optical-transfer/
- 发送端（PC 浏览器）：https://a1258333681.github.io/qrrec-optical-transfer/send/

## 离线步骤（iPad）

1. **第一次必须联网**用 Safari 打开接收端，等待几秒让 Service Worker 安装并缓存全部资源；
2. 点 Safari 的 **分享 → 添加到主屏幕**；
3. 从主屏幕图标打开一次，确认页面正常；
4. 之后关闭 Wi-Fi，再从主屏幕图标打开，仍然可以启动摄像头接收。

注意：

- 首次联网缓存完成后约 3 MB，之后不再需要网络；
- 如果清除 Safari 网站数据、把图标删除后重装，需要重新联网加载一次；
- 不要在“无痕/隐私浏览”模式下使用，隐私模式的缓存不会持久保留；
- 必须在 **Safari** 或从主屏幕打开，其他 App 内置浏览器可能不注册 Service Worker；
- 页面更新后，联网打开一次会自动拿到新缓存；离线时使用上一次缓存的版本；
- Service Worker 只保证“打开就能用”，不会改变 V6 的码流/协议；V6 与 V5.1 仍不互通。

## 离线发送端

PC 浏览器打开一次发送端后，同样会缓存全部资源，之后断网刷新也能使用。
如果完全不希望经过网络，也可以在 PC 上把 `release/web-receiver/v6` 目录挂到
任意本地静态服务器上使用（接收端需要 HTTPS 才能访问摄像头）。
