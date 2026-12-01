---
name: clean-delete
description: ลบ feature / component / store / ปุ่ม / ไฟล์ / โค้ดใด ๆ ให้เกลี้ยงไม่เหลือ ref ค้าง — สแกนหาทุกจุดที่เกี่ยวข้อง (blast radius) ก่อนลงมือ แล้วลบทีละจุด จบด้วย verify ว่าไม่เหลือ reference + typecheck/lint ผ่าน ใช้เมื่อผู้ใช้ขอให้ลบอะไรก็ตามออกจาก codebase
---

# clean-delete

ลบอะไรก็ตามออกจาก codebase ให้ **เกลี้ยง** — ไม่เหลือ import ค้าง, ไม่เหลือ reference ที่ชี้ไปของที่ลบไปแล้ว, ไม่เหลือ dead code, ไม่พัง build

> หลักคิด: การลบที่อันตรายที่สุดคือลบ "ตัวของมัน" แต่ลืมจุดอื่นที่ยังอ้างถึงมันอยู่ → build พัง หรือเหลือ dead code เงียบ ๆ
> วิธีกัน: **สแกนทุกไฟล์หาทุกจุดที่อ้างถึงก่อนเสมอ** (blast radius) แล้วค่อยลงมือ ไม่ลบทีละจุดแบบเดาว่าครบ

## ขอบเขต

- ทำงานกับ repo บนเครื่องผู้ใช้ผ่าน connected folder → ใช้ `device_bash` และ `cd` เข้า repo ก่อนทุกครั้ง
- **ปฏิบัติตามกฎ approval ของ project** (ดู CLAUDE.md) — การลบเป็นการเปลี่ยนแปลงที่ย้อนยาก จึงต้องรอบคอบเป็นพิเศษ

## ขั้นตอน

### 1. ยืนยันว่าจะลบ "อะไร" ให้ชัด

ก่อนสแกน ระบุ **target** ที่จะลบให้ชัดเจน เช่น ชื่อ symbol (`useProfileStore`), ชื่อ component (`CovidButton`), ชื่อไฟล์, feature ทั้งก้อน ถ้าผู้ใช้บอกกว้าง ๆ (เช่น "ลบ feature covid") → list สิ่งที่คิดว่าอยู่ในขอบเขตก่อน แล้วค่อยสแกน

### 2. สแกน blast radius (read-only — ยังไม่แก้อะไร)

หา **ทุกจุด** ที่อ้างถึง target ทั้ง repo:

```bash
# grep ทั้ง repo — รวม import, usage, string, comment, test, doc
grep -rniw "<target>" src app assets scripts 2>/dev/null
# ถ้า target เป็นชื่อไฟล์/path ด้วย ให้ค้นชื่อไฟล์ด้วย
grep -rn "<filename>" . --include="*.ts" --include="*.tsx" 2>/dev/null
find . -iname "*<target>*" 2>/dev/null
```

ค้นให้ครบทุกชนิดของ reference — อย่าหยุดที่จุดที่เห็นชัด:
- **import / re-export** — `import { X }`, `export { X } from`
- **usage** — เรียกใช้จริงในโค้ด
- **ไฟล์เจ้าของ** — ตัว symbol/component ถูกนิยามที่ไหน
- **ที่ซ่อนอยู่** — logout, cleanup, init, provider, DI container, event handler, router, config, barrel file (`index.ts`)
- **generated files** — ไฟล์ที่ generate อัตโนมัติ (เช่น `*.generated.ts`) **ห้ามแก้มือ** → แก้ที่ source แล้ว regenerate (ดู §4)
- **i18n / locales** — string key ที่ผูกกับของที่ลบ
- **assets** — รูป/ไอคอน/svg ที่ใช้เฉพาะของที่ลบ
- **tests / stories / mocks**
- **docs / README** — ถ้าพูดถึงของที่ลบ (README เป็น doc อยู่ในขอบเขตงานลบ)

> จาก grep รอบแรกมักเจอไม่ครบ ถ้า target ถูกอ้างแบบ alias หรือผ่าน barrel ให้ไล่ตามต่อจนจบ — "สแกนทุกไฟล์" คือเจตนาของงานนี้

### 3. สรุป blast radius เป็นตารางให้ผู้ใช้เห็น ก่อนลงมือ

ลิสต์ทุกจุดที่ต้องแตะ + จะทำอะไรกับแต่ละจุด (ลบไฟล์ / ลบบรรทัด+import / rewrite) เพื่อให้ผู้ใช้ (และตัวเราเอง) เห็นภาพรวมว่าลบแล้วกระทบที่ไหนบ้าง และยืนยันว่าไม่มีจุดไหนหลุด

| ไฟล์ | ใช้ยังไง | ต้องทำ |
|------|---------|--------|
| `store/useProfileStore.ts` | ตัว store เอง | ลบไฟล์ |
| `lib/logout.ts` | `clear()` ตอน logout | ลบบรรทัด + import |
| `useProfile.ts` | อ่าน/เขียน store | rewrite เป็น local state |

### 4. ลบทีละจุด (ไล่ตามตาราง)

ลบ **จุดที่อ้างถึง (ผู้ใช้งาน) ก่อน** แล้วค่อยลบ **ตัวเจ้าของ (ไฟล์/นิยาม) ทีหลัง** — กันช่วงกลางทางที่ไฟล์ยังอ้างถึงของที่ลบไปแล้วจน build พัง

- **แก้ไฟล์ปกติ** — ลบ import ที่ไม่ใช้แล้วด้วยเสมอ (ไม่ใช่แค่ usage) ไม่งั้นเหลือ import ค้าง
- **ลบบรรทัดที่เป็น logic จริง** — ถ้าของที่ลบเป็น data cache / state ที่มีคนอื่นพึ่ง ต้อง rewrite ส่วนนั้นให้ยังทำงานได้ (เช่น ย้ายไป local state) ไม่ใช่ลบทิ้งเฉย ๆ
- **generated file** — อย่าแก้ไฟล์ generated ด้วยมือ ให้ลบที่ source (svg/config/IDS map) แล้วรัน script regenerate ตามที่ repo กำหนด (ดู README/script ของ project) จนของที่ลบหายไปจาก generated file เอง
- **ลบไฟล์เจ้าของเป็นขั้นสุดท้าย** — หลังจากไม่มีใครอ้างถึงแล้ว
  - ถ้า `rm` ใน connected folder ติด `Operation not permitted` → เรียก `device_request_delete_permission` ขอสิทธิ์ลบก่อน อย่าบอกผู้ใช้ว่าลบไม่ได้ ถ้าผู้ใช้ไม่อนุมัติค่อยย้ายเข้า `_to_delete/` แล้วบอกผู้ใช้

### 5. Verify ว่าเกลี้ยงจริง (บังคับ — เป็นขั้นตอนสุดท้ายเสมอ)

```bash
# 5.1 ไม่เหลือ reference ใด ๆ แล้ว — ต้องได้ 0 ผลลัพธ์
grep -rniw "<target>" src app assets scripts 2>/dev/null && echo "⚠️ ยังเหลือ ref ค้าง ข้างบน" || echo "✅ เกลี้ยง ไม่เหลือ ref"

# 5.2 typecheck ผ่าน (ใช้คำสั่งของ project จริง)
npx tsc --noEmit

# 5.3 lint ผ่าน
npm run lint
```

- ถ้า grep ยังเจอ → **ยังไม่เกลี้ยง** กลับไป §4 ลบจุดที่เหลือ
- typecheck/lint บอกแค่ว่า "ไม่พัง build" — ถ้ามี warning เดิมที่ไม่เกี่ยวกับงานนี้ ให้แยกแยะและบอกผู้ใช้ตามตรงว่าอันไหนของเดิม
- ถ้า project มี test ที่เกี่ยวข้อง ให้รันด้วย

### 6. สรุปผลให้ผู้ใช้

- ตารางสรุป: แตะไฟล์อะไรบ้าง ทำอะไร
- ยืนยันผล verify: ไม่เหลือ ref / typecheck ผ่าน / lint ผ่าน
- ชี้ **จุดที่ต้องให้ผู้ใช้ตัดสินใจหรือทดสอบเอง** ถ้ามี (เช่น behavior ที่เปลี่ยนไปจากการลบ ที่ static check พิสูจน์ไม่ได้ ต้องรันดู)

## สำคัญ

- **สแกนก่อนเสมอ ลบทีหลัง** — ห้ามลบตัวเจ้าของก่อนจะรู้ว่าใครอ้างถึงมันบ้าง
- **ไม่ commit ให้** เว้นแต่ผู้ใช้สั่ง (ทำตามกฎ approval ของ project) — งานลบจบที่ verify ว่าเกลี้ยง แล้วรอผู้ใช้ทดสอบ/สั่ง commit
- **ลบ import ที่ค้างด้วยทุกครั้ง** ไม่ใช่แค่ usage
- **generated file ห้ามแก้มือ** — แก้ source แล้ว regenerate
- การลบที่กระทบ logic (data/state ที่คนอื่นพึ่ง) ต้อง rewrite ให้ยังทำงานได้ ไม่ใช่ลบทิ้งจนพัง
- ถ้าไม่แน่ใจว่าของบางอย่าง "ยังใช้อยู่ไหม" → **ถามผู้ใช้ก่อน** อย่าลบเดา ของที่ยังอาจได้ใช้ในอนาคตให้เก็บไว้
