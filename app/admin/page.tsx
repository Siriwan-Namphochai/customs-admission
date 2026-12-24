import Link from "next/link";

export default function AdminPage() {
  return (
    <main className="flex min-h-screen items-center justify-center bg-slate-950 px-4 py-10 text-white">
      <section className="w-full max-w-xl rounded-3xl border border-slate-800 bg-[#111D32] p-8">
        <h1 className="text-2xl font-semibold">พื้นที่ผู้ดูแลระบบ</h1>
        <p className="mt-3 text-slate-300">
          หน้าจัดการสมาชิกยังไม่พร้อมใช้งาน
        </p>
        <Link
          href="/dashboard"
          className="mt-6 inline-flex rounded-xl bg-cyan-400 px-5 py-3 font-semibold text-slate-950 transition hover:bg-cyan-300"
        >
          กลับไป Dashboard
        </Link>
      </section>
    </main>
  );
}
