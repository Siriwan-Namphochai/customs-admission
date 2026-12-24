
"use server";

import { createClient } from "../../src/lib/supabase/server";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

type MemberStatus = "approved" | "rejected" | "suspended";

export async function updateMemberStatus(formData: FormData) {
  const supabase = await createClient();

  // 1. ตรวจสอบผู้เข้าสู่ระบบจาก Supabase
  const {
    data: { user },
    error: authError,
  } = await supabase.auth.getUser();

  if (authError || !user) {
    throw new Error("กรุณาเข้าสู่ระบบ");
  }

  // 2. ตรวจสอบ Role จากฐานข้อมูลจริง
  const { data: admin, error: adminError } = await supabase
    .from("profiles")
    .select("role,status")
    .eq("id", user.id)
    .single();

  if (
    adminError ||
    !admin ||
    admin.role !== "super_admin" ||
    admin.status !== "approved"
  ) {
    throw new Error("คุณไม่มีสิทธิ์จัดการสมาชิก");
  }

  // 3. รับข้อมูลสมาชิก
  const userId = String(formData.get("userId") || "");
  const newStatus = String(formData.get("newStatus") || "");

  // 4. ตรวจสอบ UUID
  const uuidPattern =
    /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

  if (!uuidPattern.test(userId)) {
    throw new Error("รหัสสมาชิกไม่ถูกต้อง");
  }

  // 5. ตรวจสอบสถานะที่อนุญาต
  const allowedStatuses: MemberStatus[] = [
    "approved",
    "rejected",
    "suspended",
  ];

  if (!allowedStatuses.includes(newStatus as MemberStatus)) {
    throw new Error("สถานะไม่ถูกต้อง");
  }

  // 6. ตรวจสอบบัญชีเป้าหมาย
  const { data: target, error: targetError } = await supabase
    .from("profiles")
    .select("id,role")
    .eq("id", userId)
    .single();

  if (targetError || !target) {
    throw new Error("ไม่พบสมาชิก");
  }

  // ป้องกันการเปลี่ยนสถานะ Super Admin
  if (target.role === "super_admin") {
    throw new Error("ไม่สามารถแก้ไขบัญชี Super Admin ได้");
  }

  // 7. เปลี่ยนเฉพาะสถานะ ไม่เปลี่ยน Role
  const { error: updateError } = await supabase
    .from("profiles")
    .update({
      status: newStatus,
    })
    .eq("id", userId);

  if (updateError) {
    throw new Error("ไม่สามารถบันทึกข้อมูลได้");
  }

  // 8. โหลดหน้า Admin ใหม่
  revalidatePath("/admin");
}

export async function logoutAdmin() {
  const supabase = await createClient();

  await supabase.auth.signOut();

  redirect("/login");
}
