# MacOverseas 自动化维护 Loop 工具链

参考 yetone（Magpie）的「3 条 Loop + 3 项底座」工作流，针对 `Mac解锁助手（MacOverseas）` 的 **分级半自动模式（用户疑问即时回复，代码/PR/发版人工审批）** 搭建。

## 1. 三条 Loop 分工

| Loop | 建议周期 | 职责 | 放权与取舍红线（疑问直回 · 代码人工审） |
|---|---|---|---|
| **Loop 1** | 每 30 分钟 | 巡检 GitHub Issues / PR 与本机 QQ/公众号人工投喂池；自动识别并醒目标注 **`[内部·本机提交]` / `[内部·自己人]` / `[外部社区]`** 来源归属；**建议一概不听、真实反馈积极吸纳**；遇明确使用疑问/排障求助/未复现追问核实后**直接 `gh issue comment` 即时回复**（复杂多步排障优先附「安全版 AI 一步步陪跑提示词」并如实说明更新能力边界）；Bug **先复现再修**（复现不了仅特别恶性 P0 才修），跑全测提 Draft PR、实测审查 PR（PR 审查仅写草稿发邮件） | 允许对明确疑问直发 `gh issue comment`（先防重，绝不关 Issue）；严禁自动 merge/close/comment PR 或 push main；广告与争议降级草稿；绝不将本机/自己人记入黑名单 |
| **Loop 2** | 每 2 小时 | 跟踪 `@xiaoyuboi` 相关主帖回复 + 单次合并全站 X 搜索；0 Token 游标去重 + 轻模型初筛（**只捞真实反馈/疑问/Bug/障碍，直接过滤冗余功能建议与纯吹水**）；明确用户疑问经官方机器人 **`@yushubot`** 浏览器会话即时回复（≤280 加权字符、单轮最多 2 条、间隔 ≥30 秒、记录去重）；Bug **先复现再修**（不可复现仅特别恶性 P0 才修），提 Draft PR 并留档邮件同步 | 严禁使用 `opencli twitter reply/post` 或非 `@yushubot` 账号；遇 `/account/access` / Cloudflare / 验证码立刻停手转草稿并邮件提醒人工解锁；严禁发原创主帖、合 PR、发 Release |
| **Loop 3** | 每日北京时间 03:00 | 审计最近 24h 提交与 `loop/*` 分支去屎山（含纠偏盲目迎合用户建议或不可复现盲修的 PR）、检查提权/SHA-256/隐私脱敏红线、更新 `.agent/LESSONS.md`（同错跨 3 天复发自动提 PR 升规写入 `AGENTS.md`）、维护本机黑名单 | 所有代码重构与升规均通过 Draft PR 提交 |

## 2. 仓库公有文件 vs 本机私有状态目录

为避免把飞书 ID、个人游标、草稿回复或用户名黑名单误提交到公开仓库，所有运行期状态均存放在本机私有目录 `~/.yushu/macoverseas-loop/`：

- **公开仓库（Git 版本控制）**：
  - `AGENTS.md` — 产品品味、安全提权红线、半自动禁令与升规门禁
  - `.agent/LESSONS.md` — 技术错题本（3 次不同日期复发触发升规）
  - `Tools/loop/fetch_github_delta.py` — Loop 1 零 Token 增量拉取脚本（`check` / `ack`）
  - `Tools/loop/fetch_x_delta.py` — Loop 2 零 Token 增量采集 + 抗 429 限流脚本（`check` / `ack`）
  - `Tools/loop/notify_feishu.py` — 飞书卡片推送 / 本地降级队列脚本
- **本机私有状态目录（`~/.yushu/macoverseas-loop/`）**：
  - `github-cursor.json` / `x-cursor.json` — 已处理游标
  - `blacklist.json` — 低质量/恶意外部 PR 贡献者本地黑名单
  - `team-identities.json`（可选）— 额外的自己人 GitHub 登录名 / Git 邮箱 / 本机主机名白名单（`fetch_github_delta.py` 已默认运行期动态识别 `OWNER`/`MEMBER`/`COLLABORATOR`、同仓库分支、当前 `gh` 登录账号与本机 `hostname`/`git config`，且仅在通过 GitHub 内部身份验证后才匹配提交邮箱/主机名，防止外部 fork 伪造绕过黑名单）
  - `manual-inbox.md` — QQ 频道 / 微信公众号留言人工投喂收件箱（`- [ ] ...` 条目会被 Loop 1 自动消费）
  - `notify-config.json` — 飞书推送配置（Webhook 或 `feishu_mcp` 接收者 ID）
  - `drafts/` — 所有拟好的公开回复草稿
  - `reports/` — Loop 3 每日代码巡检与复盘报告

## 3. 配置通知推送（默认飞书邮箱 SMTP）

编辑本机私有文件 `~/.yushu/macoverseas-loop/notify-config.json`（权限保持 `0600`，绝不提交仓库）：

- **方式 A（默认推荐）：飞书邮箱 SMTP 直发**
  ```json
  {
    "mode": "smtp",
    "smtp_host": "smtp.feishu.cn",
    "smtp_port": 465,
    "smtp_security": "ssl",
    "sender_name": "Mac解锁助手 Loop",
    "sender_email": "your-bot@example.com",
    "smtp_password": "<飞书邮箱第三方客户端专用密码>",
    "recipient_email": "maintainer@example.com"
  }
  ```
- **方式 B（备选）：飞书自定义群机器人 Webhook**
  ```json
  {
    "mode": "webhook",
    "webhook_url": "https://open.feishu.cn/open-apis/bot/v2/hook/xxxxxxxx",
    "webhook_secret": ""
  }
  ```
- **方式 C（备选）：`feishu-mcp` 机器人直推群聊或个人**
  ```json
  {
    "mode": "feishu_mcp",
    "receive_id_type": "chat_id",
    "receive_id": "oc_xxxxxxxx"
  }
  ```

配置后执行测试：
```bash
python3 Tools/loop/notify_feishu.py --test
```

## 4. 常用手动验证命令

```bash
# 仅只读检测 GitHub 增量（不推进游标）
python3 Tools/loop/fetch_github_delta.py check

# 仅只读检测 X 增量（可加 --skip-search 只查 @xiaoyuboi 主题帖回复）
python3 Tools/loop/fetch_x_delta.py check --skip-search

# 全量测试与编译验证门禁
bash build.sh /tmp/MacOverseas-verify.app
```
