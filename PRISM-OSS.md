当前默认 OSS：`https://prismoss.pages.dev/config.txt`。配置缓存按 OSS 地址隔离；新地址加载失败且没有对应缓存时提示错误，不回退旧 FnCloud 面板。

# PrismVPN OSS

将 prism-config.example.json 按实际域名、版本、安装包直链填写，上传到独立的 PrismVPN OSS 对象。

构建时填写链接：

```sh
flutter build macos --dart-define=OSS_CONFIG_URL=https://your-oss.example.com/prism.json
```

多个镜像用 `|` 分隔。解析方式兼容 FnCloud 的明文 JSON、base64 JSON；保留 domain、api_path、revision、marquee、version、download、notes、download_sha256 的格式。download 也支持旧版单字符串。安装包更新内容必须属于 PrismVPN；不要复用 FnCloud 的下载地址。

手机端从底部导航进入「账号商城」，桌面端从侧栏进入。账号商城默认使用 `https://shop.fnyun.us`。可在 OSS 配置平台“账号商城”填写独立的 `shop_url` 进行覆盖；也可以在构建时使用 `--dart-define=FNSHOP_URL=https://shop.example.com` 覆盖。地址必须拥有有效 HTTPS 证书。商城直接内嵌网站，登录、商品和结算由商城网站处理，与 V2Board 账户独立；Linux 使用外部浏览器。Windows 需要 WebView2 运行时。AI 页面需要另行接入服务，当前不发起模型请求。

未传 OSS_CONFIG_URL 时，面板仍使用原有兼容配置，但不会检查安装包更新。macOS、Windows 和 Android 支持应用内下载后调用安装器，macOS 校验 DMG；提供 download_sha256 时校验 SHA256。Android 原生安装入口需要真机验收。

DMG 背景由 `swift macos/packaging/dmg/background.swift macos/packaging/dmg/background.png` 生成，布局在同目录 make_config.yaml。


## 原生账户与客服

账户余额/充值、邀请/佣金明细/划转/提现、礼品卡、文档、工单、流量明细和修改密码通过当前登录会话调用 V2Board API，不再打开面板外链。

- `crisp_id`：Crisp Website ID（不是 API 密钥）。配置后在应用内打开 Crisp 聊天；留空时“联系客服”使用原生工单。配置平台提供对应输入框。
- 礼品卡默认使用 `user/redeemgiftcard`，仅在 HTTP 404/405 时兼容 `user/gift-card/redeem`，业务失败不重复兑换。
- 提现沿用所提供 V2Board 版本的全额佣金申请工单，支付方式由 `user/comm/config` 返回。
- 充值金额与佣金划转以整数分提交。充值沿用订单支付流程；支付完成后刷新余额，不执行节点导入。
- 文档支持原生 HTML/Markdown 阅读、搜索和文本选择；不执行文档中的任意 JavaScript。

## 仪表盘每日签到

在 [PrismVPN OSS 配置平台](tools/PrismVPN-OSS.html) 导入现有配置，在「仪表盘」中选择「每日签到弹窗」的开关状态。也可以直接在原有 `ui_control` 对象中加入 `"checkin_popup": false` 来关闭，保留其余字段。更新配置修订号后，将导出内容发布到原 OSS 地址，重新启动客户端即可读取。若 OSS 加载失败，沿用上次缓存的配置。

## FnCloud 格式兼容

`domain` 支持 HTTP / HTTPS 地址和端口，`api_path`、`revision`、`version`、`download`、`notes`、`crisp_id`、`invite_url`、`group_url`、`client_url`、`shopCardColor` 和账户入口相关的 `ui_control` 按相同字段读取。账号商城可从 `more_conf.categories` 中的 FnShop 条目读取。HTTP 面板通信不加密；应优先使用 HTTPS。

配置中的功能已接入对应界面和订阅流程：

| 字段 | 实际用途 |
| --- | --- |
| `node_transform` | 仅转换客户端托管订阅；过滤说明节点和正则命中节点，清理组引用，生成专用分组。每次同步重新计算，手动配置不受影响。 |
| `home_notices` | 首页文字滚动公告或 HTML；`action: page:crisp` 打开客服。 |
| `home_banners` | 首页图片轮播，按 `width` / `height` 缩放。 |
| `ui_control.checkin_popup` | 控制仪表盘的每日签到卡片。省略或设为 `true` 时，已登录且面板开放签到的用户可见。设为 `false` 时，首页不显示卡片，也不请求签到状态。账户内签到、奖励规则及其他公告不受影响。 |
| `ui_control.home_hero` | `none` 隐藏广告展示位、`ads` 显示图片轮播；仪表盘仅在底部显示套餐剩余时长和流量，不受此开关影响，也不显示欢迎公告和广告横幅。 |
| `more_conf` | 账户页“更多服务”显示轮播和全部分类应用，点击在内嵌浏览器打开 HTTPS 页面。 |
| `startup_script` | 开启且平台匹配时显示 HTML/CSS/JavaScript 启动弹窗，每个修订内容每次启动展示一次。默认关闭。不是系统命令。 |
| `cap_api_endpoint` / `cap_captcha` | 打开时，登录前完成 Cap 人机验证；资源内置，失败可重试。与旧 FnCloud 一样是客户端验证门槛，服务端鉴权仍由 V2Board 完成。 |
| `on_celebration_on_connection` | 连接状态变为已连接时显示成功动效。 |
| `go_website/go_gift_card/go_traffic/go_crisp/go_group` | 控制账户相应入口；官网使用 `invite_url`，客户端入口使用 `client_url`。 |

平台值支持 `all`、`desktop`、`mobile`、`macos`、`windows`、`android`、`ios`、`linux`。HTML 弹窗和验证码 WebView 支持 macOS、Windows、Android；Linux 暂无内嵌 WebView，显示不可用状态。

启动弹窗提供 `PrismVPN.close()`、`PrismVPN.copy(text)`、`PrismVPN.open(httpsUrl)`，兼容旧脚本的 `FnCloud` / `fnCloud` 别名。没有原生命令或文件权限。文档页面支持 HTML 与 GitHub 风格 Markdown（含表格、链接、图片和代码块），使用原生富文本渲染，不执行文档脚本。

示例中的 FnCloud 下载链接只作格式参考，不是 PrismVPN 更新包。未指定独立 `OSS_CONFIG_URL` 时不检查安装包更新；发布时再填写 PrismVPN 的版本和安装包地址。
