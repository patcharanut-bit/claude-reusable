#!/usr/bin/env bash
# guard-bash.sh — PreToolUse (Bash)
# BLOCK จริง (exit 2) เฉพาะคำสั่งทำลายล้างที่ prompt กันไม่อยู่และจับด้วย pattern ได้แน่นอน:
#   rm -rf, git push --force (ไม่รวม --force-with-lease), git reset --hard, git clean -fd
# หลักฐานปี 2026: block แบบนี้ (ชุดแคบ จับได้ 100%) คือ hook ที่ "คุ้ม" จริง
# ไม่ block logic/heuristic หยาบ (เช่น try/catch หาย) เพราะ false positive จะทำให้โดนปิดทิ้ง
set -euo pipefail

input="$(cat || true)"
cmd=""
if command -v jq >/dev/null 2>&1; then
  cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null || true)"
else
  cmd="$(printf '%s' "$input" | grep -oE '"command"[[:space:]]*:[[:space:]]*"[^"]+"' | head -1 | sed -E 's/.*:"([^"]+)"/\1/' || true)"
fi
[ -z "$cmd" ] && exit 0

block() { echo "⛔ guard-bash: บล็อกคำสั่งอันตราย → $1" >&2; echo "   ถ้าจงใจจริง ให้เจ้าของรันเองนอก Claude หรือปรับ guard-bash.sh" >&2; exit 2; }

# rm -rf (รองรับ -fr, -r -f, --recursive --force สลับลำดับ)
printf '%s' "$cmd" | grep -qE '(^|[^[:alnum:]_])rm[[:space:]]+(-[[:alnum:]]*[rf][[:alnum:]]*[[:space:]]+)*(-[[:alnum:]]*[rf]|--recursive|--force)' && block "rm -rf"
# git push --force (แต่ปล่อย --force-with-lease ซึ่งปลอดภัยกว่า)
if printf '%s' "$cmd" | grep -qE 'git[[:space:]]+push' && printf '%s' "$cmd" | grep -qE -- '(--force([^-]|$)|-f([^-]|$))' && ! printf '%s' "$cmd" | grep -qE -- '--force-with-lease'; then
  block "git push --force"
fi
printf '%s' "$cmd" | grep -qE 'git[[:space:]]+reset[[:space:]]+--hard' && block "git reset --hard"
printf '%s' "$cmd" | grep -qE 'git[[:space:]]+clean[[:space:]]+.*-[[:alnum:]]*f' && block "git clean -f"

exit 0
