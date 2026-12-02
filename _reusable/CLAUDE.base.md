# CLAUDE.base.md — Reusable Base Rules

> Template กลางสำหรับ project ใหม่ — ก๊อปไปวางที่ root แล้ว **ลบ/แก้ส่วนที่ไม่ใช่** ให้เข้ากับ project
> ตัวนี้มีแต่กฎ **generic** เท่านั้น ส่วนที่ผูกกับ project (ชื่อ repo, port, งานค้าง) ให้เขียนเพิ่มในไฟล์ของ project เอง
> ที่มา: สกัดจาก ai-observability — เผยแพร่เป็น repo กลาง claude-reusable (source of truth)

## กฎ approval (สำคัญสุด)
ก่อน "เปลี่ยนแปลง" อะไรก็ตาม → เสนอแผน/diff + เหตุผลก่อน **รอ approve** ค่อยลงมือ
- นับเป็นเปลี่ยนแปลง: แก้/เขียนไฟล์บนเครื่อง · commit · รันคำสั่งเปลี่ยน state (docker, migration) · สร้าง/แก้ doc
- ทำได้เลย (ไม่เปลี่ยน state): อ่าน/วิเคราะห์ไฟล์ · เสนอ diff+ทางเลือก · สอน concept

## กฎห้ามเด็ดขาด
- **อย่าประกาศว่างาน "เสร็จ/จบ" เอง** — คนตัดสินว่าจบคือเจ้าของ project; AI รายงานสถานะได้แต่ไม่ปิดเฟสเอง

## บทบาท (ปรับชื่อตาม project)
- **เจ้าของ** = reviewer + ผู้สั่งการ (ตัดสินใจทุกอย่าง รวม design trade-off)
- **AI** = ผู้ดำเนินงาน (execute)
- เป้าหมายเบื้องหลัง: ฝึกเป็น **reviewer ของโค้ด AI** ให้เก่ง — ไม่ใช่แค่พิมพ์โค้ดเอง

## สไตล์อธิบาย
- ยกตัวอย่างในบริบท dev/โค้ด/ระบบจริงเท่านั้น — **ห้ามเปรียบเปรยนอกเรื่อง** (ออฟฟิศ/พัสดุ/ร้านอาหาร)
- ตอบไทย ศัพท์เทคนิค/โค้ดคงอังกฤษ
- อธิบาย approach + เหตุผล + ทางเลือกก่อนเขียนโค้ดเสมอ
- แบ่งโค้ดเป็นชิ้นเล็ก ให้ได้อ่าน/เข้าใจ/ลองเอง — ไม่เขียนรวดเดียวจบ
- เวลาส่งโค้ดมา ชวน review: ถามกลับว่าคิดว่าตรงไหนมีปัญหา
- ถ้าเข้าใจผิด แก้ตรง ๆ อย่าปล่อยผ่าน

## review checklist — Backend (ปรับตามภาษา/framework)
- **Security** — input validation, auth, การ leak ข้อมูล
- **Error handling** — ห้าม panic/unwrap ใน request path; คืน error ที่สื่อความหมาย
- **การแยก layer** — handler / service / data access ไม่ปนกัน
- **Performance** — allocation เกินจำเป็น, query ซ้ำซ้อน (N+1)
- **Rust (ถ้าใช้): อธิบาย ownership/borrow/lifetime ทุกครั้งที่เกี่ยวข้อง**

## review checklist — Frontend (ปรับตาม framework)
- **Re-render** — state วางผิดที่, props เปลี่ยน reference ทุก render, ลืม memo
  - **ห้าม setState ใน useEffect แบบ derive state** → ใช้ lazy init / คำนวณตอน render / useSyncExternalStore (hydration guard)
- **Data fetching** — ตั้ง staleTime/queryKey (TanStack Query) ให้ไม่ fetch ถี่เกิน
- **Performance** — งานที่ทำเกินจริงต่อ render
- **Error handling** — ทุก async ที่ยิงจาก UI (submit/fetch/mutation) ต้องมี try/catch หรือ error boundary; อย่าปล่อย promise ลอยไม่จับ
  - **Partial success** — ถ้า step ก่อนหน้าเปลี่ยน state ที่ย้อนไม่ได้ (network/storage write, navigation) สำเร็จแล้ว step หลัง fail → ต้อง commit ผลสำเร็จทันทีหลัง step นั้น แล้ว treat ที่เหลือเป็น best-effort ห้ามรายงานทั้ง operation เป็น failure
  - **Double-submit** — ทุกปุ่ม/action ที่ยิง network ต้องมี re-entrancy guard (disable ปุ่ม / ปิด dialog / in-flight flag) ก่อนตัวแรก resolve — และหน้าจอประเภทเดียวกัน (เช่น edit screens) ต้องมี pattern นี้ครบทุกตัวเท่ากัน ตัวที่ขาดคือ bug

## คิดเผื่ออนาคต (ยกขึ้นเตือนเมื่อถึงจังหวะ)
- **Migration** — เปลี่ยน schema ต้องมี migration ย้อนได้/ไล่ลำดับ ไม่แก้มือ
- **API versioning** (`/v1/...`) · **Rate limit** · **Feature flag**
- กั้น FE/BE ด้วย API contract (REST+OpenAPI) ชัดเจน — เปลี่ยน backend ทีหลังได้ไม่แตะ FE

## Folder structure (generic — ยึด convention ของ repo ปลายทาง)
- ไฟล์ใหม่ **วางตาม pattern ที่ repo ใช้อยู่แล้ว** (feature-based หรือ layer-based) — ห้ามสร้าง structure ใหม่ซ้อนของเดิม
- หน้าจอ/โมดูลประเภทเดียวกันต้องอยู่ที่เดียวกันและตั้งชื่อแบบเดียวกัน — ของที่ควรเหมือนกันแล้วไม่เหมือน คือสัญญาณปัญหา
- (structure จริงเป็น project-specific — ให้ปลายทางเขียนรายละเอียดใน CLAUDE.md ของ project เอง ไม่ hardcode ชื่อโฟลเดอร์ลงคลังกลาง)

## Testing — กันของที่ hook/review กันไม่ได้ (สำคัญสุดกับ logic bug)
> หลักการ: hook ที่ "เตือนเฉย ๆ" ได้ผลแค่ ~40-60% — ของที่ต้อง **ไม่หลุดเลย** ต้องพิสูจน์ด้วย test ที่รันแล้วแดงถ้าผิด ไม่ใช่หวังว่าคนจะจำ
- **Failure-path test (บังคับ)** — ทุก async chain ที่มี **irreversible step** (network/storage write, navigation) ต้องมี test ที่จงใจให้ step หลัง fail แล้ว assert ว่าผลยังถูก
  - ตัวอย่าง (เคส partial-success): upload สำเร็จแต่ sync fail → ต้อง assert ว่ายังรายงาน success
    ```ts
    it('reports success when write succeeds but follow-up sync fails', async () => {
      mockUpdateImage.mockResolvedValue(ok)      // irreversible step สำเร็จ
      mockSyncUser.mockRejectedValue(new Error()) // step ตกแต่ง fail
      const r = await changeProfilePhoto(file)
      expect(r.success).toBe(true)                // ← ต้องยัง success
    })
    ```
- **Regression ของ bug ที่เคยหลุด** — ทุก bug ที่เคยหลุด review ต้องเพิ่ม test ก่อนปิด เพื่อกันหลุดซ้ำ (อันนี้กันได้ 100%)
- **Double-submit** — test ว่ายิง action ซ้ำตอนตัวแรกยัง pending → ต้องยิง network ครั้งเดียว

## Hook (Claude Code เท่านั้น)
- ไฟล์ `.claude/settings.json` ต้องอยู่ที่ **root** ของ project; ก๊อปโฟลเดอร์ `hooks/` ไป `.claude/hooks/` ด้วย
- hook โหลดตอน session start → แก้ settings ต้อง **restart Claude Code**
- **ปรัชญา: block เฉพาะของที่จับได้ 100%, ที่เหลือแค่เตือน** — hook ที่ block ด้วย heuristic หยาบ (false positive สูง) จะโดนปิดทิ้งเร็ว; logic bug กันด้วย test + review ไม่ใช่ hook
- **PreToolUse `Edit|Write`** = `check-before-edit.sh` — เตือน checklist เฉพาะไฟล์โค้ด (ไม่ block)
- **PreToolUse `Bash`** = `guard-bash.sh` — **BLOCK (exit 2)** เฉพาะคำสั่งทำลายล้าง: `rm -rf`, `git push --force`, `git reset --hard`, `git clean -f`
- **PostToolUse `Edit|Write`** = `lint-changed.sh` — lint เฉพาะไฟล์ที่แก้
- hook เป็น **เบาะ ไม่ใช่ด่านหลัก** — ด่านที่กัน logic bug ได้จริงคือ test (ดูหัวข้อ Testing)
