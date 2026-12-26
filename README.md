## 夸克网盘 Skill 安装指南

> ⚠️ **非官方声明**：本项目是**第三方补丁版，不是夸克官方发布**。原始 Skill 来自 [quark-clouddrive/quarkclouddrive_offical](https://github.com/quark-clouddrive/quarkclouddrive_offical) v1.0.11（Apache-2.0）。夸克网盘相关商标、服务与版权归其权利人所有。详细安装步骤见 [安装说明.md](安装说明.md)。

本仓库的 Skill 位于 `skills/quarkclouddrive/`（与官方仓库结构一致），推荐通过 skills CLI 安装：

```bash
npx skills add https://github.com/GetLogBy/QuarkCloudDrive-patched/skills --skill quarkclouddrive
```

把下面这段话复制给你的 Agent
```
帮我安装 https://github.com/GetLogBy/QuarkCloudDrive-patched
```
---

## 夸克网盘 CLI 使用说明

适用版本：**quarkclouddrive v1.0.11-patched**

本文面向**直接使用命令行**的场景，不依赖任何 AI Agent / Skill。安装步骤见同目录的 [安装说明.md](安装说明.md)。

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

日常解绑用 `unauthorize`；完整卸载请走 [安装说明.md](安装说明.md) 第五节。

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
| `--session-input` / `--session-id` | 兼容保留。补丁版已禁用遥测，**可省略** |

任意子命令加 `--help` 可查看最新参数，例如：

```bash
$CLI --help
$CLI upload --help
$CLI download resume --help
```

---

### 十一、补丁版注意

- `update` 会返回「更新功能已禁用」，属预期，不是故障。升级请按 [安装说明.md](安装说明.md) 第六节手动替换。
- 本 CLI 在任意终端 / cron / 脚本中均可运行，无需处于某个 AI Agent 环境。
- 运行期间只应连接夸克官方 API（`open-api-drive.quark.cn`、`pan.quark.cn` 等），不应出现 `px.wpk.quark.cn` / `px.effirst.com`。

### 十二、安全与隐私

- 安装脚本 `scripts/install.sh` 仅做本地环境自检，不联网、不下载、不执行远程代码、不请求 sudo。
- 卸载脚本 `scripts/uninstall.sh` 默认只撤销当前 skill 的授权并清除当前配置；旧版全局目录需显式加 `--purge-legacy` 才会删除。
- 凭据文件权限为 `0600`，配置目录权限为 `0700`；补丁版已停用追踪 SDK 并移除上报域名。
- 本仓库是第三方补丁版，**非夸克官方发布**；请遵守夸克网盘服务条款。

### 十三、许可证与署名

- 本项目基于 [quark-clouddrive/quarkclouddrive_offical](https://github.com/quark-clouddrive/quarkclouddrive_offical) v1.0.11（Apache License 2.0）修改。
- 修改内容与署名见 [NOTICE](NOTICE)，许可证全文见 [LICENSE](LICENSE)。
- 「夸克」「夸克网盘」等商标归其权利人所有；本项目与夸克官方无隶属、合作或背书关系。

### 十四、仓库结构

```text
QuarkCloudDrive-patched/
├── README.md                  # 项目说明
├── 安装说明.md                # 安装 / 卸载 / 升级指南
├── LICENSE                    # Apache License 2.0
├── NOTICE                     # 上游署名与修改声明
├── quarkclouddrive-1.0.11-patched.zip  # 可手动解压的发布包
└── skills/
    └── quarkclouddrive/       # Skill 目录（skills CLI 识别路径）
        ├── SKILL.md
        ├── references/
        └── scripts/
```
