import type { Metadata } from "next";
import PracticeExamRunner from "./practice-exam-runner";

export const metadata: Metadata = {
  title: "ทำข้อสอบนักวิชาการศุลกากรปฏิบัติการ | Customs Admission",
  description: "ทำข้อสอบฝึกหัดต้นฉบับ 200 ข้อ พร้อมเลือกรูปแบบการเฉลย",
};

export default function CustomsOfficerPracticePage() {
  return <PracticeExamRunner />;
}
