import Link from "next/link";

export default function Home() {
  return (
    <main className="min-h-screen bg-slate-950 text-white">
      <nav className="flex items-center justify-between border-b border-slate-800 px-8 py-6">
        <h1 className="text-2xl font-bold text-amber-400">
          CUSTOMS ADMISSION
        </h1>

        <div className="flex gap-4">
          <Link
            href="/login"
            className="rounded-lg border border-amber-400 px-5 py-2"
          >
            เข้าสู่ระบบ
          </Link>

          <Link
            href="/register"
            className="rounded-lg bg-amber-400 px-5 py-2 font-bold text-slate-950"
          >
            สมัครสมาชิก
          </Link>
        </div>
      </nav>

      <section className="mx-auto max-w-5xl px-6 py-28 text-center">
        <p className="mb-5 tracking-widest text-amber-400">
          ONLINE MOCK EXAMINATION
        </p>

        <h2 className="text-4xl font-bold leading-tight md:text-6xl">
          เตรียมความพร้อม
          <br />
          สู่การเป็นนักวิชาการศุลกากร
        </h2>

        <p className="mt-8 text-lg text-slate-300">
          แพลตฟอร์มจำลองการสอบ พร้อมข้อสอบ 20 ชุด
          ระบบจับเวลา ตรวจคะแนน และวิเคราะห์ผลสอบ
        </p>

        <div className="mt-10 flex justify-center gap-4">
          <Link
            href="/register"
            className="rounded-xl bg-amber-400 px-8 py-4 font-bold text-slate-950"
          >
            เริ่มสมัครสมาชิก
          </Link>

          <Link
            href="/login"
            className="rounded-xl border border-slate-500 px-8 py-4"
          >
            เข้าสู่ระบบ
          </Link>
        </div>
      </section>

      <section className="mx-auto grid max-w-5xl gap-6 px-6 pb-20 md:grid-cols-3">
        {[
          ["20 ชุด", "ข้อสอบจำลอง"],
          ["ระบบจับเวลา", "จำลองสนามสอบ"],
          ["วิเคราะห์คะแนน", "พัฒนาจุดอ่อน"],
        ].map(([title, desc]) => (
          <div
            key={title}
            className="rounded-2xl border border-slate-700 p-8 text-center"
          >
            <h3 className="text-2xl font-bold text-amber-400">{title}</h3>
            <p className="mt-3 text-slate-300">{desc}</p>
          </div>
        ))}
      </section>

      <footer className="border-t border-slate-800 py-8 text-center text-slate-500">
        © 2026 Customs Admission
        <p className="mt-2 text-xs">
          เว็บไซต์เตรียมสอบอิสระ ไม่ใช่เว็บไซต์ทางการของกรมศุลกากร
        </p>
      </footer>
    </main>
  );
}
