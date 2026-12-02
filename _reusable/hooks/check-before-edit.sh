#!/usr/bin/env bash
# check-before-edit.sh — PreToolUse (Edit|Write)
# แสดง review checklist "ก่อนแก้โค้ด" เฉพาะไฟล์โค้ด (.ts/.tsx/.js/.jsx/.rs/.py ฯลฯ)
# ไฟล์ config/docs/อื่น ๆ -> เงียบ (ลด alert fatigue)
#
# นี่คือ "เบาะเตือน" (advisory) ไม่ block — หลักฐานปี 2026 ว่า advisory ได้ compliance ~40-60%
# ของที่ต้องกันจริง (partial-success ฯลฯ) อยู่ที่ test + review-pr ไม่ใช่ที่ echo ตัวนี้
set -euo pipefail

input="$(cat || true)"
file_path=""
if command -v jq >/dev/null 2>&1; then
  file_path="$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_input.path // empty' 2>/dev/null || true)"
else
  file_path="$(printf '%s' "$input" | grep -oE '"file_path"[[:space:]]*:[[:space:]]*"[^"]+"' | head -1 | sed -E 's/.*:"([^"]+)"/\1/' || true)"
fi

# ไม่รู้ path -> เงียบ ปล่อยผ่าน
[ -z "$file_path" ] && exit 0

ext="${file_path##*.}"
case "$ext" in
  ts|tsx|js|jsx|mjs|cjs|rs|py|go|java|kt|swift) ;;   # ไฟล์โค้ด -> แสดง checklist
  *) exit 0 ;;                                        # config/docs/อื่น ๆ -> เงียบ
esac

printf '%s\n' \
'⚠️  ก่อนแก้โค้ด — ไล่ checklist ให้ครบ (เตือน ไม่ block):' \
'PROCESS: (1) ขอ approve diff ก่อน (2) ดู review checklist ใน CLAUDE.md (3) หลัง commit ต้อง re-read+verify' \
'FRONTEND: re-render (state ผิดที่ / ลืม memo / setState ใน useEffect) · performance ต่อ render · error handling (ทุก async จาก UI มี try/catch หรือ error boundary)' \
'ASYNC: partial-success (irreversible step สำเร็จแต่ step หลัง fail → รายงานผลถูกไหม) · double-submit guard ครบทุก sibling screen' \
'BACKEND: migration ย้อนได้ · API versioning (/v1) · rate limit · feature flag — ไล่เมื่อแตะ schema/endpoint' \
'ARCH: layer ไม่ปน (handler/service/data) · ไฟล์ใหม่วางตาม folder convention repo เดิม' \
'TEST: async chain ที่มี irreversible step → มี test ไล่ failure-path (step หลัง fail แล้ว assert ผลยังถูก) หรือยัง?'
exit 0
