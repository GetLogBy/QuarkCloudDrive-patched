#!/usr/bin/env bash
# 本地环境自检脚本（补丁版：不联网、不下载、不执行远程代码、不请求 sudo）
set -euo pipefail

REQUIRED_NODE_MAJOR=16

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ "$(basename "$SCRIPT_DIR")" = "scripts" ]; then
  SKILL_DIR="$(dirname "$SCRIPT_DIR")"
else
  SKILL_DIR="$SCRIPT_DIR"
fi

CLI_ENTRY="$SKILL_DIR/scripts/quark-drive.cjs"
OS_TYPE=""

info()  { printf '[info]  %s\n' "$*"; }
warn()  { printf '[warn]  %s\n' "$*"; }
error() { printf '[error] %s\n' "$*" >&2; }

detect_os() {
  info "Step 1: 检测运行环境..."
  case "$(uname -s)" in
    Linux*)                     OS_TYPE="linux" ;;
    Darwin*)                    OS_TYPE="mac" ;;
    CYGWIN*|MINGW*|MSYS*)       OS_TYPE="windows" ;;
    *)
      error "不支持的操作系统: $(uname -s)"
      return 1
      ;;
  esac
  info "检测到操作系统: ${OS_TYPE}"
}

check_node() {
  info "Step 2: 检测 Node.js 环境..."
  if ! command -v node >/dev/null 2>&1; then
    error "未检测到 Node.js，请先安装 Node.js v${REQUIRED_NODE_MAJOR}+：https://nodejs.org/"
    return 1
  fi

  local node_version major_version
  node_version="$(node --version)"
  major_version="$(printf '%s' "$node_version" | sed -E 's/^v([0-9]+).*/\1/')"
  if ! [[ "$major_version" =~ ^[0-9]+$ ]]; then
    error "无法识别 Node.js 版本: ${node_version}"
    return 1
  fi
  if [ "$major_version" -lt "$REQUIRED_NODE_MAJOR" ]; then
    error "Node.js 版本过低（当前 ${node_version}，需要 v${REQUIRED_NODE_MAJOR}+）：https://nodejs.org/"
    return 1
  fi
  info "当前 Node.js 版本: ${node_version}"
}

verify_cli() {
  info "Step 3: 验证 CLI 可用性..."
  if [ ! -f "$CLI_ENTRY" ]; then
    error "CLI 入口文件不存在: $CLI_ENTRY"
    return 1
  fi

  local version_output
  if ! version_output="$(node "$CLI_ENTRY" --version 2>&1)"; then
    error "CLI 自检失败: $version_output"
    return 1
  fi
  info "CLI 可用，版本: ${version_output}"
}

main() {
  info "=== quarkclouddrive CLI 本地自检（补丁版） ==="
  echo ""

  if ! detect_os; then
    exit 1
  fi
  if ! check_node; then
    exit 1
  fi
  if ! verify_cli; then
    exit 1
  fi

  echo ""
  info "✅ 环境检查通过"
  info "  安装目录: ${SKILL_DIR}"
  info "  入口脚本: ${CLI_ENTRY}"
  info "  运行 node scripts/quark-drive.cjs --help 开始使用"
}

main "$@"
