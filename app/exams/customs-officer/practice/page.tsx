import type { Metadata } from "next";
import { Suspense } from "react";
import PracticeExamRunner from "./practice-exam-runner";

export const metadata: Metadata = {
  title: "ทำข้อสอบนักวิชาการศุลกากรปฏิบัติการ | Customs Admission",
  description: "ทำข้อสอบฝึกหัดต้นฉบับ 200 ข้อ พร้อมเลือกรูปแบบการเฉลย",
};

type PracticePageProps = {
  searchParams: Promise<{ topicGroup?: string | string[] }>;
};

export default function CustomsOfficerPracticePage({
  searchParams,
}: PracticePageProps) {
  return (
    <Suspense fallback={<PracticePageFallback />}>
      <PracticeExamContent searchParams={searchParams} />
    </Suspense>
  );
}

async function PracticeExamContent({ searchParams }: PracticePageProps) {
  const { topicGroup } = await searchParams;
  const initialTopicGroup =
    typeof topicGroup === "string" ? topicGroup : null;

  return <PracticeExamRunner initialTopicGroup={initialTopicGroup} />;
}

function PracticePageFallback() {
  return (
    <main className="min-h-screen bg-slate-950 px-4 py-8 text-white sm:px-6 lg:px-8">
      <div className="mx-auto max-w-4xl rounded-3xl border border-slate-800 bg-[#111D32] p-6 sm:p-8">
        <p className="text-sm text-slate-300">กำลังเตรียมข้อสอบตามหัวข้อที่เลือก...</p>
      </div>
    </main>
  );
}
