
"use client";

import { useState } from "react";
import { createClient } from "../../src/lib/supabase/client";
import { useRouter } from "next/navigation";
import Link from "next/link";

export default function LoginPage() {
  const router = useRouter();

  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [message, setMessage] = useState("");
  const [loading, setLoading] = useState(false);

  async function handleLogin(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();

    setLoading(true);
    setMessage("");

    const supabase = createClient();

    // เข้าสู่ระบบ
    const {
      data: { user },
      error: loginError,
    } =
      await supabase.auth.signInWithPassword({
        email,
        password,
      });

    if (loginError || !user) {
      setMessage("อีเมลหรือรหัสผ่านไม่ถูกต้อง");
      setLoading(false);
      return;
    }

    // ตรวจสอบข้อมูลสมาชิก
    const { data: profile, error: profileError } =
      await supabase
        .from("profiles")
        .select("role,status")
        .eq("id", user.id)
        .maybeSingle();

    if (profileError) {
      await supabase.auth.signOut();

      setMessage("ไม่สามารถอ่านข้อมูลสมาชิกได้ กรุณาติดต่อผู้ดูแลระบบ");
      setLoading(false);
      return;
    }

    if (!profile) {
      await supabase.auth.signOut();

      setMessage("ไม่พบข้อมูลสมาชิก กรุณาติดต่อผู้ดูแลระบบ");
      setLoading(false);
      return;
    }

    // ตรวจสอบสถานะ
    if (profile.status !== "approved") {
      await supabase.auth.signOut();

      const messages: Record<string, string> = {
        pending: "บัญชีของคุณกำลังรออนุมัติ",
        rejected: "คำขอสมัครสมาชิกของคุณถูกปฏิเสธ",
        suspended: "บัญชีของคุณถูกระงับการใช้งาน",
        expired: "สิทธิ์การใช้งานของคุณหมดอายุ",
      };

      setMessage(
        messages[profile.status] ||
        "บัญชีของคุณยังไม่ได้รับอนุญาต"
      );

      setLoading(false);
      return;
    }

    // ส่งผู้ใช้ไปยังหน้าตามสิทธิ์
    if (profile.role === "super_admin") {
      router.replace("/admin");
    } else if (profile.role === "admin") {
      router.replace("/admin");
    } else {
      router.replace("/dashboard");
    }

    router.refresh();
  }

  return (
    <main className="min-h-screen bg-[#080F1E] flex items-center justify-center p-5">

      <div className="w-full max-w-md bg-[#111D32] border border-slate-800 rounded-2xl p-8 text-white">

        <div className="text-center mb-8">

          <h1 className="text-3xl font-bold text-amber-400">
            CUSTOMS ADMISSION
          </h1>

          <p className="text-slate-400 mt-3">
            เข้าสู่ระบบเพื่อใช้งานแพลตฟอร์ม
          </p>

        </div>

        <form onSubmit={handleLogin} className="space-y-5">

          <div>
            <label className="block mb-2 text-sm">
              อีเมล
            </label>

            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="example@email.com"
              required
              className="w-full bg-slate-900 border border-slate-700 rounded-xl p-3 outline-none focus:border-amber-400"
            />
          </div>

          <div>
            <label className="block mb-2 text-sm">
              รหัสผ่าน
            </label>

            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="กรอกรหัสผ่าน"
              required
              className="w-full bg-slate-900 border border-slate-700 rounded-xl p-3 outline-none focus:border-amber-400"
            />
          </div>

          {message && (
            <div className="bg-red-900/30 border border-red-800 text-red-300 rounded-xl p-3 text-sm">
              {message}
            </div>
          )}

          <button
            type="submit"
            disabled={loading}
            className="w-full bg-amber-400 hover:bg-amber-300 text-slate-950 font-bold rounded-xl p-3 disabled:opacity-50"
          >
            {loading ? "กำลังตรวจสอบ..." : "เข้าสู่ระบบ"}
          </button>

        </form>

        <div className="text-center mt-7 text-sm text-slate-400">

          ยังไม่มีบัญชี?

          <Link
            href="/register"
            className="text-amber-400 ml-2 hover:underline"
          >
            สมัครสมาชิก
          </Link>

        </div>

      </div>

    </main>
  );
}
