
"use client";

import { useState } from "react";
import { createClient } from "@/lib/supabase/client";
import Link from "next/link";

export default function RegisterPage() {
  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [message, setMessage] = useState("");
  const [loading, setLoading] = useState(false);

  async function handleRegister(e: React.FormEvent) {
    e.preventDefault();
    setLoading(true);
    setMessage("");

    try {
      const supabase = createClient();
      const { error } = await supabase.auth.signUp({
        email,
        password,
        options: {
          data: {
            full_name: name
          }
        }
      });

      if (error) {
        setMessage(
          error.code === "user_already_exists"
            ? "อีเมลนี้มีบัญชีอยู่แล้ว กรุณาเข้าสู่ระบบ"
            : error.message
        );
        return;
      }

      setMessage(
        "สมัครสมาชิกสำเร็จ กรุณายืนยันอีเมล (หากระบบกำหนด) และรอ Super Admin อนุมัติสิทธิ์"
      );
    } catch (error) {
      setMessage(
        error instanceof Error
          ? error.message
          : "เกิดข้อผิดพลาดระหว่างสมัครสมาชิก กรุณาลองใหม่"
      );
    } finally {
      setLoading(false);
    }
  }

  return (
    <main className="min-h-screen bg-slate-950 flex items-center justify-center p-6">

      <form
        onSubmit={handleRegister}
        className="w-full max-w-md bg-white rounded-2xl p-8 text-slate-900"
      >

        <h1 className="text-2xl font-bold text-center">
          สมัครสมาชิก
        </h1>

        <p className="text-center text-slate-500 mt-2 mb-8">
          Customs Admission
        </p>

        <label className="block mb-2">ชื่อ-นามสกุล</label>

        <input
          className="w-full border rounded-lg p-3 mb-5"
          value={name}
          onChange={(e) => setName(e.target.value)}
          required
        />

        <label className="block mb-2">อีเมล</label>

        <input
          type="email"
          className="w-full border rounded-lg p-3 mb-5"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          required
        />

        <label className="block mb-2">รหัสผ่าน</label>

        <input
          type="password"
          minLength={8}
          className="w-full border rounded-lg p-3 mb-6"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          required
        />

        <button
          type="submit"
          disabled={loading}
          className="w-full bg-amber-400 p-3 rounded-lg font-bold disabled:opacity-50"
        >
          {loading ? "กำลังสมัคร..." : "สมัครสมาชิก"}
        </button>

        {message && (
          <p className="mt-5 text-center text-sm text-blue-700">
            {message}
          </p>
        )}

        <p className="text-center mt-6 text-sm">
          มีบัญชีแล้ว?{" "}
          <Link href="/login" className="text-blue-700">
            เข้าสู่ระบบ
          </Link>
        </p>

      </form>

    </main>
  );
}
