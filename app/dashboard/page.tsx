"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { createClient } from "../../src/lib/supabase/client";

type Profile = {
  full_name: string | null;
  email: string | null;
  role: string;
  status: string;
};

const statusLabels: Record<string, string> = {
  approved: "อนุมัติแล้ว",
  pending: "รออนุมัติ",
  rejected: "ถูกปฏิเสธ",
  suspended: "ถูกระงับ",
  expired: "หมดอายุ",
};

const roleLabels: Record<string, string> = {
  super_admin: "Super Admin",
  admin: "ผู้ดูแลระบบ",
  member: "สมาชิก",
};

export default function DashboardPage() {
  const router = useRouter();
  const [profile, setProfile] = useState<Profile | null>(null);
  const [errorMessage, setErrorMessage] = useState("");
  const [loading, setLoading] = useState(true);
  const [signingOut, setSigningOut] = useState(false);

  useEffect(() => {
    let active = true;

    async function loadProfile() {
      try {
        const supabase = createClient();
        const {
          data: { user },
          error: authError,
        } = await supabase.auth.getUser();

        if (!active) {
          return;
        }

        if (authError) {
          throw authError;
        }

        if (!user) {
          router.replace("/login");
          return;
        }

        const { data, error } = await supabase
          .from("profiles")
          .select("full_name,email,role,status")
          .eq("id", user.id)
          .maybeSingle();

        if (error) {
          throw error;
        }

        if (!active) {
          return;
        }

        if (!data) {
          setErrorMessage("ไม่พบข้อมูลสมาชิก กรุณาติดต่อผู้ดูแลระบบ");
          return;
        }

        setProfile(data);
      } catch (error) {
        if (active) {
          setErrorMessage(
            error instanceof Error
              ? `โหลดข้อมูลสมาชิกไม่สำเร็จ: ${error.message}`
              : "โหลดข้อมูลสมาชิกไม่สำเร็จ กรุณาลองใหม่"
          );
        }
      } finally {
        if (active) {
          setLoading(false);
        }
      }
    }

    void loadProfile();

    return () => {
      active = false;
    };
  }, [router]);

  async function handleSignOut() {
    setSigningOut(true);
    setErrorMessage("");

    try {
      const supabase = createClient();
      const { error } = await supabase.auth.signOut();

      if (error) {
        throw error;
      }

      router.replace("/login");
      router.refresh();
    } catch (error) {
      setErrorMessage(
        error instanceof Error
          ? `ออกจากระบบไม่สำเร็จ: ${error.message}`
          : "ออกจากระบบไม่สำเร็จ กรุณาลองใหม่"
      );
    } finally {
      setSigningOut(false);
    }
  }

  return (
    <main className="min-h-screen bg-slate-950 px-5 py-10 text-white">
      <section className="mx-auto max-w-3xl rounded-2xl border border-slate-800 bg-[#111D32] p-8">
        <header className="flex flex-wrap items-start justify-between gap-4">
          <div>
            <p className="text-sm tracking-widest text-amber-400">
              CUSTOMS ADMISSION
            </p>
            <h1 className="mt-2 text-3xl font-bold">Dashboard</h1>
          </div>
          <button
            type="button"
            onClick={handleSignOut}
            disabled={signingOut}
            className="rounded-lg border border-slate-600 px-4 py-2 text-sm hover:border-amber-400 disabled:opacity-50"
          >
            {signingOut ? "กำลังออกจากระบบ..." : "ออกจากระบบ"}
          </button>
        </header>

        {loading ? (
          <p className="mt-8 text-slate-300">กำลังโหลดข้อมูลสมาชิก...</p>
        ) : errorMessage ? (
          <p className="mt-8 rounded-xl border border-red-800 bg-red-900/30 p-4 text-red-300">
            {errorMessage}
          </p>
        ) : profile ? (
          <div className="mt-8">
            <h2 className="text-xl font-semibold">
              ยินดีต้อนรับ {profile.full_name || profile.email || "สมาชิก"}
            </h2>
            <div className="mt-6 grid gap-4 sm:grid-cols-2">
              <div className="rounded-xl border border-slate-700 p-5">
                <p className="text-sm text-slate-400">อีเมล</p>
                <p className="mt-2 break-all">{profile.email || "-"}</p>
              </div>
              <div className="rounded-xl border border-slate-700 p-5">
                <p className="text-sm text-slate-400">สิทธิ์</p>
                <p className="mt-2">
                  {roleLabels[profile.role] || profile.role}
                </p>
              </div>
              <div className="rounded-xl border border-slate-700 p-5 sm:col-span-2">
                <p className="text-sm text-slate-400">สถานะบัญชี</p>
                <p className="mt-2">
                  {statusLabels[profile.status] || profile.status}
                </p>
              </div>
            </div>
            {profile.status === "approved" ? (
              <div className="mt-6">
                <p className="text-slate-300">
                  เข้าสู่ระบบสำเร็จ พร้อมใช้งานแพลตฟอร์ม
                </p>
                <Link
                  href="/exams/customs-officer"
                  className="mt-5 inline-block rounded-xl bg-amber-400 px-5 py-3 font-semibold text-slate-950 hover:bg-amber-300"
                >
                  ดูข้อสอบนักวิชาการศุลกากรปฏิบัติการ
                </Link>
              </div>
            ) : (
              <p className="mt-6 text-amber-300">
                บัญชีนี้ยังไม่ได้รับอนุมัติ กรุณาติดต่อผู้ดูแลระบบ
              </p>
            )}
          </div>
        ) : null}

        <Link
          href="/"
          className="mt-8 inline-block text-sm text-amber-400 hover:underline"
        >
          กลับหน้าหลัก
        </Link>
      </section>
    </main>
  );
}
