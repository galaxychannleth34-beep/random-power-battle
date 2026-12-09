RANDOM POWER BATTLE — ชุดเริ่มต้นเกมออนไลน์

ไฟล์ในชุดนี้
- index.html / style.css / game.js : หน้าเกมและระบบเล่นเบื้องต้น
- config.js : ใส่ Supabase Project URL และ Publishable key (ใส่ไว้ให้แล้ว)
- schema.sql : ตารางห้องและ RPC สำหรับสร้าง/เข้าร่วมห้อง/พร้อม/เริ่ม/ซิงก์สถานะ

วิธีติดตั้ง
1) เปิด https://supabase.com/dashboard แล้วเลือกโปรเจกต์ที่สร้างไว้
2) ไปที่ SQL Editor > New query
3) เปิด schema.sql คัดลอกทั้งหมดไปวาง แล้วกด Run
4) ไปที่ Authentication > Providers แล้วเปิด Anonymous Sign-ins
5) ไปที่ Database > Publications (หรือ Realtime) แล้วเพิ่มตาราง public.battle_rooms ใน publication supabase_realtime
6) อัปโหลดไฟล์ทั้งหมดในโฟลเดอร์นี้ไปยัง Cloudflare Pages (Direct Upload) หรือโฮสต์ static site ที่รองรับ HTTPS
7) เปิดเว็บจาก URL ที่ได้ ทดลองสร้างห้องบนอุปกรณ์หนึ่ง และเข้าร่วมด้วยรหัสจากอีกอุปกรณ์

ข้อควรทราบ
- โหมดคนเดียวกับบอทเล่นได้ในเครื่องโดยไม่ต้องเชื่อมต่อฐานข้อมูล
- ระบบออนไลน์เป็นต้นแบบ: มีห้องและซิงก์สถานะผ่าน Supabase Realtime แต่การคำนวณการต่อสู้ยังอยู่ฝั่งเบราว์เซอร์ จึงยังไม่ใช่ระบบแข่งขันที่ป้องกันการโกง
- เวอร์ชันนี้มีเผ่าพันธุ์และพลังมากกว่า 100 รายการ โดยสุ่มด้วยการเลือกแบบ uniform จากรายการ
- ระบบต่อสู้ต้นแบบใช้การผลัดตา; ยังไม่ใช่ real-time action combat
- อย่าใส่ Supabase Secret/service_role key ใน config.js หรือไฟล์หน้าเว็บ
- ก่อนเปิดให้คนทั่วไปใช้จริง ควรเพิ่มระบบตรวจสอบฝั่งเซิร์ฟเวอร์, rate limit, การหมดอายุห้อง, การจัดการ reconnect และการทดสอบ RLS

ข้อมูลเชื่อมต่อ
Project URL: https://gvskspekgqwdxeeometg.supabase.co
Publishable key ถูกใส่ใน config.js ตามที่ผู้ใช้ให้ไว้


แก้ไข SQL เวอร์ชันล่าสุด
หากก่อนหน้านี้พบ ERROR: function public.create_battle_room(text) does not exist ให้ลบข้อความ SQL เดิมใน SQL Editor ทั้งหมด แล้วนำ schema.sql เวอร์ชันใหม่นี้ไปวางและกด Run อีกครั้ง (ไฟล์นี้จัดลำดับสร้างฟังก์ชันก่อน GRANT แล้ว และรองรับการรันซ้ำสำหรับตาราง/นโยบายเดิม)
