#!/usr/bin/env bash
# 卸载脚本（补丁版）：撤销当前授权并清除本 skill 的本地配置。
# 默认不删除系统全局命令，也不删除旧版全局目录；如需清理旧版安装，显式传 --purge-legacy。
set -euo pipefail

PURGE_LEGACY="false"
for arg in "$@"; do
  case "$arg" in
    --purge-legacy) PURGE_LEGACY="true" ;;
    -h|--help)
      cat <<'USAGE'
用法: bash scripts/uninstall.sh [--purge-legacy]

默认行为:
  - 调用 CLI logout 撤销本机授权，并删除当前 skill 的本地配置目录
  - 仅清理明确指向本 skill 的旧版全局命令符号链接
  - 保留 skill 目录本身，需由调用方确认后再删除

--purge-legacy:
  - 额外删除旧版全局命令 (/usr/local/bin/quarkclouddrive*)
  - 额外删除旧版全局目录 (~/.quarkclouddrive)
  - 仅在你确认没有其他夸克网盘 CLI 安装时使用
USAGE
      exit 0
      ;;
    *)
      printf '[error] 未知参数: %s\n' "$arg" >&2
      exit 2
      ;;
  esac
done

if [ -z "${HOME:-}" ]; then
  printf '[error] HOME 环境变量未设置，无法安全卸载\n' >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ "$(basename "$SCRIPT_DIR")" = "scripts" ]; then
  SKILL_DIR="$(dirname "$SCRIPT_DIR")"
else
  SKILL_DIR="$SCRIPT_DIR"
fi

CLI_ENTRY="$SKILL_DIR/scripts/quark-drive.cjs"
LEGACY_GLOBAL_DIR="$HOME/.quarkclouddrive"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'

info()  { printf "${GREEN}[info]${NC}  %s\n" "$*"; }
warn()  { printf "${YELLOW}[warn]${NC}  %s\n" "$*"; }
error() { printf "${RED}[error]${NC} %s\n" "$*" >&2; }

revoke_auth() {
  info "Step 1: 撤销本机授权并清除当前 skill 配置 (logout)..."
  if [ -f "$CLI_ENTRY" ]; then
    local output
    if output="$(node "$CLI_ENTRY" logout 2>&1)"; then
      info "  已撤销本机授权并清除当前 skill 的本地配置"
    elif printf '%s' "$output" | grep -q '未登录'; then
      info "  当前未登录，无需撤销授权"
    else
      warn "  撤销本机授权失败（可能未登录或网络异常），继续卸载"
    fi
  else
    info "  未找到 CLI 入口文件，跳过授权撤销"
  fi
}

remove_legacy_global_command() {
  info "Step 2: 检查旧版全局命令..."

  case "$(uname -s)" in
    Linux*|Darwin*)
      local symlink="/usr/local/bin/quarkclouddrive"
      if [ -L "$symlink" ]; then
        local target
        target="$(readlink "$symlink" 2>/dev/null || true)"
        case "$target" in
          "$SKILL_DIR"/*)
            if rm -f "$symlink" 2>/dev/null; then
              info "  已删除指向本 skill 的全局命令: $symlink"
            else
              warn "  删除全局命令失败（可能需要 sudo 权限）: $symlink"
            fi
            ;;
          *)
            if [ "$PURGE_LEGACY" = "true" ]; then
              if rm -f "$symlink" 2>/dev/null; then
                info "  已删除旧版全局命令: $symlink"
              else
                warn "  删除全局命令失败（可能需要 sudo 权限）: $symlink"
              fi
            else
              warn "  跳过非本 skill 的全局命令符号链接: $symlink -> ${target:-未知}（如需清理请加 --purge-legacy）"
            fi
            ;;
        esac
      elif [ -f "$symlink" ]; then
        if [ "$PURGE_LEGACY" = "true" ]; then
          if rm -f "$symlink" 2>/dev/null; then
            info "  已删除旧版全局命令: $symlink"
          else
            warn "  删除失败（可能需要 sudo 权限）: $symlink"
          fi
        else
          warn "  发现可能属于其他安装的全局命令: $symlink（如需清理请加 --purge-legacy）"
        fi
      else
        info "  未发现旧版全局命令，跳过"
      fi
      ;;
    CYGWIN*|MINGW*|MSYS*)
      local win_usr_bin
      win_usr_bin="$(cygpath -u "$(cygpath -w /usr/local/bin)" 2>/dev/null || echo "/usr/local/bin")"
      local win_files=(
        "$win_usr_bin/quarkclouddrive"
        "$win_usr_bin/quarkclouddrive.cmd"
        "$win_usr_bin/quarkclouddrive.ps1"
      )
      local found="false"
      for f in "${win_files[@]}"; do
        if [ -f "$f" ] || [ -L "$f" ]; then
          found="true"
          if [ "$PURGE_LEGACY" = "true" ]; then
            if rm -f "$f" 2>/dev/null; then
              info "  已删除旧版全局命令: $f"
            else
              warn "  删除失败: $f"
            fi
          else
            warn "  跳过旧版全局命令: $f（如需清理请加 --purge-legacy）"
          fi
        fi
      done
      if [ "$found" = "false" ]; then
        info "  未发现旧版全局命令，跳过"
      fi
      ;;
    *)
      warn "  不支持的操作系统: $(uname -s)，跳过全局命令清理"
      ;;
  esac
}

remove_legacy_global_dir() {
  info "Step 3: 检查旧版全局目录..."
  if [ -d "$LEGACY_GLOBAL_DIR" ]; then
    if [ "$PURGE_LEGACY" = "true" ]; then
      rm -rf -- "$LEGACY_GLOBAL_DIR"
      info "  已删除旧版全局目录: $LEGACY_GLOBAL_DIR"
    else
      warn "  保留旧版全局目录: $LEGACY_GLOBAL_DIR（如需清理请加 --purge-legacy）"
    fi
  else
    info "  未发现旧版全局目录，跳过"
  fi
}

print_result() {
  local divider
  divider="$(printf '%0.s─' {1..50})"

  printf '\n%s\n' "$divider"
  printf "${GREEN}${BOLD}✅ quarkclouddrive CLI 卸载完成${NC}\n\n"
  printf "  已处理以下内容:\n"
  printf "  • 当前 skill 的授权与配置 (logout)\n"
  printf "  • 指向本 skill 的全局命令符号链接（--purge-legacy 时含旧版）\n\n"
  printf "  skill 目录未删除，请确认后自行移除:\n"
  printf "  • ${BOLD}%s${NC}\n" "$SKILL_DIR"
  if [ "$PURGE_LEGACY" != "true" ] && [ -d "$LEGACY_GLOBAL_DIR" ]; then
    printf "\n  ${YELLOW}旧版全局目录保留: %s${NC}\n" "$LEGACY_GLOBAL_DIR"
  fi
  printf '\n%s\n\n' "$divider"
}

main() {
  info "=== quarkclouddrive CLI 卸载脚本（补丁版） ==="
  echo ""
  revoke_auth
  remove_legacy_global_command
  remove_legacy_global_dir
  print_result
}

main "$@"
