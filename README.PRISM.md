# PrismVPN

基于 FlClash 的独立 V2Board 客户端，使用 Flutter，保留上游 LICENSE。

## 开发与预览

使用 Flutter 3.47.6。安装 Go、Rust、Xcode 和 CocoaPods，按仓库 AGENTS.md 构建。

```sh
flutter pub get
flutter test test/widgets/prism_auth_test.dart
flutter run -d macos --dart-define=SAFE_MODE=true
```

本地预览使用 SAFE_MODE，避免改变宿主机代理设置。发布构建不传此开关。

默认 OSS：`https://prismoss.pages.dev/config.txt`，可通过 `--dart-define=OSS_CONFIG_URL=https://example.com/config.txt` 覆盖。配置字段见 PRISM-OSS.md。

## GitHub 上传范围

本目录为 PrismVPN 源码根目录。父目录 FnCloud 是另一项目，不应一起上传。
不要上传 build、.dart_tool、签名证书、环境密钥和本地下载的 OSS 快照。
核心依赖说明见 .gitmodules；独立仓库导入时需保留子模块引用或按其许可证导入核心源码。

## 功能状态

密码登录、注册、找回密码与 V2Board API 对接。Google / GitHub / Telegram 当前为登录页占位，原生 OAuth 凭证交接尚未完成。AI 当前为界面展示。
