# QuarkCloudDrive-patched

[Skill补丁说明](https://github.com/GetLogBy/QuarkCloudDrive-patched#%E5%A4%B8%E5%85%8B%E7%BD%91%E7%9B%98-skill-%E8%A1%A5%E4%B8%81%E7%89%88%E5%AE%89%E8%A3%85%E8%AF%B4%E6%98%8E)
[CLI补丁说明](https://github.com/GetLogBy/QuarkCloudDrive-patched#%E5%A4%B8%E5%85%8B%E7%BD%91%E7%9B%98-cli-%E4%BD%BF%E7%94%A8%E8%AF%B4%E6%98%8E)

## 夸克网盘 Skill 补丁版安装说明

适用版本：**quarkclouddrive v1.0.11-patched**（基于官方 v1.0.11-1e57fff 二次打包）

本包为官方 Skill 的**安全加固补丁版**，功能与官方版一致，行为差异见文末《补丁版行为差异》。

---

### 一、环境要求

| 项目 | 要求 |
|---|---|
| 操作系统 | Linux / macOS / Windows（Git Bash 或 WSL） |
| Node.js | **≥ v16**（命令行执行 `node --version` 检查） |
| unzip | Linux/macOS 通常自带；Windows 请在 Git Bash / WSL 中操作 |

Node.js 未安装或版本过低时，可从官网 <https://nodejs.org/> 下载安装（补丁版安装脚本不会自动安装 Node，请自行准备）。

---

### 二、安装步骤

#### 1. 解压到 Agent 的全局 skills 目录

请解压到你的 Agent 平台的全局技能目录（**不要**安装到项目级目录或临时目录，否则技能只对单个项目生效或随项目清理丢失）：

| Agent 平台 | 参考路径 |
|---|---|
| PI-Desktop / PI Agent | `~/.agents/skills/quarkclouddrive/` |
| Claude Code | `~/.claude/skills/quarkclouddrive/` |
| 其他平台 | 其文档所述的全局 skills 目录下的 `quarkclouddrive/` 子目录 |

```bash
mkdir -p <全局skills目录>/quarkclouddrive
unzip quarkclouddrive-1.0.11-patched.zip -d <全局skills目录>/quarkclouddrive
```

解压后应得到以下结构：

```
quarkclouddrive/
├── SKILL.md          # 技能说明（供 Agent 模型阅读）
├── references/       # 各功能域详细文档
└── scripts/          # CLI 运行时
    ├── install.sh    # 安装/自检脚本
    ├── uninstall.sh  # 卸载脚本
    ├── quark-drive.cjs
    └── hash-worker.cjs
```

#### 2. 运行安装自检

```bash
cd <全局skills目录>/quarkclouddrive
bash scripts/install.sh
```

补丁版此脚本**只做本地检查**（操作系统、Node 版本、CLI 可用性），不从网络下载任何内容。看到「✅ 安装完成」即通过。

#### 3. 验证 CLI 可用

```bash
node scripts/quark-drive.cjs --version
# 应输出版本号（如 1.0.11-1e57fff）

node scripts/quark-drive.cjs search --keyword test
# 未登录时应返回类似 {"code":-103,"msg":"未登录..."} 的 JSON，属正常
```

> 若你使用的 Agent 平台以扁平 `.md` 文件发现技能，目录式安装后可在全局 skills 目录下另建一个指向本技能的扁平入口文件（frontmatter 中 `name`、`description` 加正文指引到本目录）；多数平台会自动递归扫描子目录中的 `SKILL.md`，无需额外操作。

---

### 三、登录授权（一次性）

```bash
cd <全局skills目录>/quarkclouddrive
node scripts/quark-drive.cjs login
```

- 命令会自动打开浏览器跳转夸克授权页，**在浏览器中确认授权**后命令自动返回，全程阻塞等待。
- 无图形界面/浏览器的环境可使用授权码方式：`node scripts/quark-drive.cjs login --token <授权码>`。
- 登录成功后，凭据保存在本技能目录内的 `.data/<环境>/config.json`。

换设备或授权过期时，重新执行 `login` 即可。

---

### 四、日常使用

所有命令均通过 CLI 调用（在技能目录内执行，或用绝对路径引用 `scripts/quark-drive.cjs`）：

```bash
node scripts/quark-drive.cjs <command> [options]
```

| 命令 | 用途 |
|---|---|
| `search --keyword <关键词>` | 搜索网盘文件（`--category` 可按类型过滤） |
| `upload [文件路径...]` | 上传文件/目录（支持断点续传） |
| `download --fid <id>` | 下载网盘文件 |
| `share [fid...]` | 创建分享链接 |
| `saveas` | 转存他人分享到自己网盘 |
| `login` / `logout` | 登录授权 / 注销授权 |
| `--help` | 查看全部命令与参数 |

各功能的详细用法、输出格式约定与 Agent 行为规则，见技能目录内 `SKILL.md` 与 `references/` 下的对应文档。

> **Agent 使用注意**：如由 AI Agent 调用本技能，请遵循 `SKILL.md` 中的约定（如每次调用前先跑 `scripts/install.sh` 自检、搜索结果展示规则等）。补丁版的 `--session-input` / `--session-id` 公共参数已无实际用途，可省略。

---

### 五、卸载

**两步操作，缺一不可**（第一步会撤销服务端授权）：

```bash
cd <全局skills目录>/quarkclouddrive
bash scripts/uninstall.sh      # 撤销设备授权 + 清除本地配置（含 .data/ 内登录态）
rm -rf <全局skills目录>/quarkclouddrive   # 删除技能文件本身
```

卸载属不可逆操作，执行前请确认。

---

### 六、升级

补丁版**自动更新已禁用**（`node scripts/quark-drive.cjs update` 会返回"更新功能已禁用"，属预期行为，不是故障）。升级方式为**手动**：

1. 获取新版官方 zip；
2. 若需保留补丁，先对新版 zip 重新打补丁（禁遥测 / 禁更新 / 去 Agent 环境检测 / 凭据路径迁移），得到新的 `-patched.zip`；
3. 解压覆盖技能目录（覆盖前可先执行 `uninstall.sh`，登录态会保留在 `.data/`，覆盖后无需重新登录，除非新版改变了配置格式）。

> 注意：官方原版包含遥测上报与自更新逻辑，直接安装官方新版会恢复这些行为。

---

### 七、补丁版行为差异（与官方原版对比）

| # | 项目 | 官方原版 | 补丁版 |
|---|---|---|---|
| 1 | 遥测上报 | 上报设备机器码、操作统计到统计服务 | **完全移除**，零遥测连接 |
| 2 | 自动更新 | `install.sh`/`update` 从服务端拉取并覆盖脚本（无签名校验） | **全部禁用**，仅本地自检 |
| 3 | Agent 环境检测 | 仅允许在受支持的 AI Agent 内运行，否则拒绝执行 | **已解除**，任意环境可直接运行 |
| 4 | 凭据存储 | 写入技能目录下按环境命名的裸目录 | 统一收纳到技能目录内 `.data/<环境>/`，旧位置凭据首次运行自动迁移 |

不受影响的功能：网盘全部业务 API（搜索/上传/下载/分享/转存）、OAuth 登录授权、断点续传、卸载流程。

---

### 八、常见问题

**Q：`update` 提示"更新功能已禁用"？**
A：预期行为。本补丁版升级请走手动替换（见第六节）。

**Q：安装/运行时报"无法识别当前 Agent 环境"？**
A：说明装的是官方原版而非补丁版，请确认解压的是 `quarkclouddrive-1.0.11-patched.zip`。

**Q：提示未登录（code -103）？**
A：先执行第三节登录流程。

**Q：想确认没有遥测？**
A：可临时屏蔽统计域名（`px.wpk.quark.cn`、`px.effirst.com`）观察，或用网络抓包工具验证 CLI 运行期间仅连接夸克官方 API 域名。

## 夸克网盘 CLI 使用说明

适用版本：**quarkclouddrive v1.0.11-patched**

本文面向**直接使用命令行**的场景，不依赖任何 AI Agent / Skill。安装步骤见同目录的《安装说明.md》。

下文约定：

```bash
# 进入技能目录后执行（或把 CLI 路径换成绝对路径）
cd <技能目录>
CLI="node scripts/quark-drive.cjs"
```

所有命令均输出 **NDJSON**（每行一条 JSON），便于脚本解析。成功时 `code` 为 `0`，失败时 `code` 为负数或服务端错误码，错误信息在 `msg` 字段。

---

### 一、登录与账号

#### 登录（浏览器 OAuth）

```bash
$CLI login
```

命令会打开浏览器跳转夸克授权页，**在页面上确认授权**后自动返回。全程阻塞等待，超时或取消则失败。

无图形界面 / 无浏览器时，用授权码登录：

```bash
$CLI login --token <授权码>
```

凭据保存在技能目录内 `.data/<环境>/config.json`。换设备或授权过期时重新执行即可。

#### 查看账号信息

```bash
$CLI get-user-info
```

返回昵称、会员类型、容量等。未登录时返回 `-103`。

#### 解除授权

```bash
$CLI unauthorize          # 仅撤销当前设备授权，保留 CLI
$CLI logout               # 撤销授权并清除本地配置（卸载脚本内部调用）
```

日常解绑用 `unauthorize`；完整卸载请走《安装说明.md》第五节。

---

### 二、搜索

```bash
$CLI search --keyword "旅行照片"
$CLI search --keyword "报价单" --category 4 --size 20
```

| 参数 | 说明 |
|---|---|
| `--keyword <string>` | 关键词，最长 50 字符 |
| `--size <1-100>` | 返回条数，默认 100 |
| `--category <n>` | 按类型过滤：`0` 文件夹 / `1` 视频 / `2` 音频 / `3` 图片 / `4` 文档 / `5` 种子 / `6` 其他 / `7` 压缩包 / `8` 应用 |
| `--stdout-only` | 仅 stdout，不写搜索结果卡片文件 |

输出中每条文件通常含 `fid`（文件 ID）、`file_name`、`size`、`file_type`、`updated_at` 等。后续上传以外的操作都靠 `fid`。

> 脚本解析建议：逐行 `JSON.parse`，取 `type == "result"` 那一行的 `data`。

---

### 三、上传

```bash
$CLI upload ./report.pdf
$CLI upload ./photos ./docs/readme.md
$CLI upload ./archive.zip --parent-fid <目标目录fid>
```

| 参数 | 说明 |
|---|---|
| 位置参数 `[paths...]` | 本地文件或文件夹，可多个；文件夹会递归上传 |
| `--parent-fid <fid>` | 目标目录。不传则走 CLI 默认位置 |
| `--file-path <path>` | 兼容旧写法，等价于位置参数 |

支持断点续传。大文件中断后可用任务子命令恢复：

```bash
$CLI upload list                          # 列出任务，可 --state pending/paused/failed/success
$CLI upload resume --record-id <任务ID>   # 恢复；文件被挪走过再加 --file-path
$CLI upload delete --record-id <任务ID>   # 删除任务记录
```

---

### 四、下载

```bash
$CLI download --fid <fid>
$CLI download --fid <fid> --output-dir ./out --overwrite
```

| 参数 | 说明 |
|---|---|
| `--fid <fid>` | 网盘文件 ID（必填） |
| `--output-dir <dir>` | 输出目录，默认 `./downloads` |
| `--overwrite` | 同名覆盖；不传则自动重命名 |

断点续传：

```bash
$CLI download list                         # 可 --state pending/paused/failed/completed
$CLI download resume --record-id <任务ID>
$CLI download delete --record-id <任务ID>
```

---

### 五、分享与转存

#### 创建分享

```bash
$CLI share <fid1> <fid2>
$CLI share <fid> --title "资料包" --url-type 1 --expired-type 1
```

| 参数 | 说明 |
|---|---|
| 位置参数 `[fids...]` | 要分享的文件 ID，可多个 |
| `--title <string>` | 分享标题 |
| `--url-type <n>` | 链接类型（公开 / 私密，以 CLI 帮助为准） |
| `--expired-type <n>` | 过期策略 |

成功时 `data.share_url` 为分享地址；私密链接还会返回 `data.passcode`（提取码）。

#### 查看分享内容

```bash
$CLI share-detail --url "https://pan.quark.cn/s/xxxx"
$CLI share-detail --url "..." --passcode abcd --page 1 --size 50 --pdir-fid 0
```

`--pdir-fid` 用于进入子目录（根目录为 `0`）。翻页用 `--page` / `--size`。

#### 在分享内搜索

```bash
$CLI share-search --url "https://pan.quark.cn/s/xxxx" --keyword "发票"
```

#### 转存到自己的网盘

```bash
# 转存整个分享
$CLI saveas --url "https://pan.quark.cn/s/xxxx"

# 只转存指定文件
$CLI saveas --url "..." --fid-list "fid1,fid2" --passcode abcd

# 指定保存位置
$CLI saveas --url "..." --to-pdir-path "归档/2024"
```

| 参数 | 说明 |
|---|---|
| `--url` | 分享链接（必填） |
| `--save-all` | 转存全部（默认，与 `--fid-list` 互斥） |
| `--fid-list` | 指定文件 ID，逗号分隔 |
| `--passcode` | 提取码 |
| `--to-pdir-path` | 保存目录路径（推荐） |
| `--to-pdir-fid` | 保存目录 FID（高级） |

不指定目录时不要传 `"0"`，让 CLI 使用内部默认位置。

---

### 六、文件操作

#### 创建文件夹

```bash
$CLI create-folder --dir-path "项目/2024"
$CLI create-folder --dir-path "草稿" --parent-fid <父目录fid>
```

#### 移动文件

```bash
$CLI move <fid1> <fid2> --target-fid <目标目录fid>
```

---

### 七、相册整理

仅适用于个人照片 / 图片 / 视频，不适用于文档、资料整理。

```bash
$CLI organize --query "把去年日本旅行的照片按东京大阪京都分开"
```

服务端可能返回「文件数量较多，请确认复制还是移动」。确认后：

```bash
$CLI organize-copy --task-id <任务ID>    # 复制（原文件保留）
$CLI organize-move --task-id <任务ID>    # 移动（原文件搬走）
```

---

### 八、AI 助手（文件总结 / 知识问答）

先 `search` 拿到相关文件的 `fid`，再调用：

```bash
$CLI summary --query "总结这份报告的结论" --fid-list "fid1,fid2"
$CLI qa      --query "根据这些资料，月入一万怎么定投？" --fid-list "fid1,fid2,fid3"
```

最多支持约 10000 个文件。成功时 `msg` / `data` 已是完整回复，脚本可直接打印。

---

### 九、输出格式与脚本示例

每条命令 stdout 可能有多行 JSON。业务结果通常在：

```json
{"code":0,"msg":"...","action":"search","type":"result","data":{...}}
```

常见错误码：

| code | 含义 | 处理 |
|---|---|---|
| `-103` | 未登录 | 先执行 `login` |
| `-104` | 无法识别 Agent 环境 | 装的不是补丁版，请换 `-patched.zip` |
| `11001` | Access Token 过期 | 重新 `login` |
| 其他非 0 | 见 `msg` | 按文案处理，不要猜测 |

提取成功结果的示例（bash + python）：

```bash
$CLI search --keyword "发票" | python3 -c '
import sys, json
for line in sys.stdin:
    line = line.strip()
    if not line: continue
    try:
        obj = json.loads(line)
    except json.JSONDecodeError:
        continue
    if obj.get("type") == "result":
        if obj.get("code") != 0:
            print("ERR", obj.get("msg"), file=sys.stderr); sys.exit(1)
        for f in (obj.get("data") or {}).get("file_list") or []:
            print(f.get("fid"), f.get("file_name"))
'
```

---

### 十、公共参数

| 参数 | 说明 |
|---|---|
| `-h, --help` | 查看该命令帮助 |
| `-V, --version` | 仅顶层有效，输出版本号 |
| `--verbose` | 详细日志打到 stderr，不影响 JSON 结果 |
| `--session-input` / `--session-id` | 兼容保留。补丁版已移除遥测，**可省略** |

任意子命令加 `--help` 可查看最新参数，例如：

```bash
$CLI --help
$CLI upload --help
$CLI download resume --help
```

---

### 十一、补丁版注意

- `update` 会返回「更新功能已禁用」，属预期，不是故障。升级请按《安装说明.md》第六节手动替换。
- 本 CLI 在任意终端 / cron / 脚本中均可运行，无需处于某个 AI Agent 环境。
- 运行期间只应连接夸克官方 API（`open-api-drive.quark.cn`、`pan.quark.cn` 等），不应出现 `px.wpk.quark.cn` / `px.effirst.com`。
