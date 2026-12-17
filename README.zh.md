[한국어](README.ko.md) | [English](README.en.md) | [日本語](README.ja.md) | [中文](README.zh.md)

准备: [Cloudflare](https://dash.cloudflare.com/sign-up) 免费账号、Google 账号、Node.js


# Gmail 中继 API 一键安装

供 AI 代理使用的窄范围 Gmail 中继 API。只允许邮件查询、标签和过滤器，阻止发送、回收站和永久删除。令牌按代理分别保存。

## 简单安装

1. 解压文件。
2. Mac 双击 `install.command`，Windows 双击 `install.bat`。Mac 首次可能需要右键点击 → 打开。
3. 出现 Cloudflare 登录窗口时登录并允许。
4. 从账户表中输入要部署的账户编号。
5. 依次粘贴三个 Google 秘密值。输入时会显示与字符数相同的星号。
6. 最后出现 `configured: true` 即完成。

代理令牌会自动生成并保存到钥匙串。再次运行会继续使用已保存的令牌。

## 详细安装

### 1. Google 项目和 Gmail API

1. 在[创建项目](https://console.cloud.google.com/projectcreate)中创建项目。
2. 启用 [Gmail API](https://console.cloud.google.com/apis/library/gmail.googleapis.com)。

### 2. 创建 OAuth 客户端

1. 在[凭据](https://console.cloud.google.com/apis/credentials)中开始创建凭据。
2. API 选择 Gmail API，数据类型选择用户数据。
3. 应用名称不能包含 Gmail 等 Google 产品名。例如：`My Agent Mail`。
4. 应用类型选择 Web 应用。
5. 已获授权的重定向 URI 填入以下地址。

```text
https://developers.google.com/oauthplayground
```

6. 点击创建，复制客户端 ID 和密钥。

### 3. 添加测试用户

1. 在 [OAuth 同意屏幕](https://console.cloud.google.com/auth/overview)中打开目标对象（Audience）。
2. 把自己的 Gmail 添加为测试用户。不添加会出现 403 access_denied。

### 4. 获取刷新令牌

1. 在 [OAuth Playground](https://developers.google.com/oauthplayground) 右上角齿轮中开启 Use your own OAuth credentials，填入客户端 ID 和密钥。
2. 输入以下两个权限范围，点击 Authorize APIs。

```text
https://www.googleapis.com/auth/gmail.modify
https://www.googleapis.com/auth/gmail.settings.basic
```

3. 用自己的账户登录，勾选两个权限后继续。
4. 点击 Exchange authorization code for tokens，复制 Refresh token。

如果同意屏幕处于测试状态，刷新令牌可能在几天后过期。届时只需重做这一步并替换 `GOOGLE_REFRESH_TOKEN`。

### 5. 部署和秘密值

在终端运行一行命令。

```bash
./install.sh
```

秘密值共五个。

```text
MUSE_BEARER_TOKEN
PICKLE_BEARER_TOKEN
GOOGLE_CLIENT_ID
GOOGLE_CLIENT_SECRET
GOOGLE_REFRESH_TOKEN
```

Muse 和 Pickle 的令牌应为不同的 32 位以上随机值。新代理只需添加 `NAME_BEARER_TOKEN` 秘密值。Google 秘密值会检查格式：客户端 ID 必须以 `.apps.googleusercontent.com` 结尾，密钥必须以 `GOCSPX-` 开头，刷新令牌必须以 `1//` 开头。

### 6. 验证

- `GET /health` 返回 `configured: true` 表示秘密值已全部填入。
- 无令牌调用标签列表应返回 401。
- 用令牌能查询标签列表表示连接成功。
- 502 和令牌刷新失败表示刷新令牌过期或客户端值错误。

## AI 代理指南

代理使用此 API 时的流程。

1. 先用 `GET /health` 确认 `configured: true`。
2. 用自己的令牌查询标签列表确认连接。令牌只能从安全存储中取出，不得写入聊天、文档或日志。
3. 修改邮件或创建过滤器前，先向用户展示范围和目标数量并获得批准。
4. 同一列表只查询一次，用快照分析，不重复查询。
5. 变更失败或超时后，先查询确认当前状态。第一个请求可能已经生效。

允许范围：

- 邮件列表查询、单封邮件查询（元数据和正文）
- 标签列表、创建、删除
- 添加和移除标签、批量修改
- 过滤器列表、创建、删除

拒绝范围：

- 发送邮件、移入回收站、永久删除、过滤器转发
- 修改 `TRASH`、`SPAM` 等系统标签

批准规则：

- 新邮件自动加标签只能在已确认规则内进行。
- 现有邮件批量修改、删除、归档、发送只能在批准后进行。
- 某个令牌泄漏时只更换该代理的令牌。不要合并为一个共享令牌。
