# FnCloud V2Board 独立客户端

来源：用户提供的 FlClash-main。EZ-Theme 的 src/api/auth.js、shop.js、dashboard.js 与提供的 V2Board 用户控制器作为接口依据。

## 配置

`lib/services/v2board/brand.dart` 沿用旧 FnCloud 已提交版本的 OSS 链接、品牌与备用面板。可通过 `--dart-define=OSS_CONFIG_URL=https://...` 覆盖，多个镜像用 `|` 分隔。

支持 OSS 明文 JSON、base64 JSON 和单行 HTTPS 域名；读取 domain、api_path、revision、marquee。其他旧 OSS 扩展（远程脚本、节点改写、升级安装）尚未迁移。TLS 证书必须有效。

## 开发

使用 Flutter 3.47.6（此次独立 SDK 在 /private/tmp/flclash-flutter-3.47.6）。

```sh
flutter pub get
flutter test test/services/v2board/contract_test.dart
flutter analyze --no-fatal-infos
flutter build macos --debug --dart-define=SAFE_MODE=true
```

安全模式由编译参数 `--dart-define=SAFE_MODE=true` 显式开启，默认关闭，并非所有本地构建都会自动开启。本地预览采用安全模式，不接管系统代理、DNS 或 TUN。正式发行不传该参数（或显式设为 false），在目标平台完成系统 VPN/TUN 授权后使用真实连接。

## 流程

邮箱登录 → 获取套餐权益 → 选择套餐/周期/优惠码 → 创建订单 → 网页支付或二维码 → 服务端确认订单完成 → 下载并校验订阅 → 应用到 FlClash 核心 → 用户开启 VPN。

余额抵扣后的零元订单不依赖第三方支付方式。关闭支付页保留待付款订单，可在账户的订单记录继续。Stripe 内嵌卡片支付（type=2）提示选择其他方式。

主界面保留 FlClash 原版首页、导航、连接按钮和动效。V2Board 入口位于桌面侧边栏和移动端底部导航的“账户”，套餐、订单与同步使用原版列表和页面导航。登录后有可用套餐时自动导入订阅，随后通过原版节点页和连接按钮使用。接口与会话逻辑在 lib/services/v2board/。登录密码不持久化，登录会话存于应用 SharedPreferences。

## 尚需真实环境验收

需要测试账号验证正式登录、实际订单付款与到账、订阅可用节点、macOS/Android/Windows 的 VPN/TUN 权限和联网。模拟测试不能证明这些真实服务可用。当前保留上游应用标识，正式发布前需要分配独立 bundle/application ID、签名与安装包名称，避免覆盖原版。
