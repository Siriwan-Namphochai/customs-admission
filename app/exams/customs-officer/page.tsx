import Link from "next/link";

export const metadata = {
  title: "ข้อสอบนักวิชาการศุลกากรปฏิบัติการ | Customs Admission",
  description:
    "ภาพรวมเนื้อหาความรู้เฉพาะตำแหน่ง ภาค ข สำหรับเตรียมสอบนักวิชาการศุลกากรปฏิบัติการ",
};

const subjects = [
  {
    number: "01",
    title: "กฎหมายศุลกากรและกฎหมายที่เกี่ยวข้อง",
    emphasis: "80 ข้อ",
    summary:
      "ทบทวนกฎหมายหลักด้านศุลกากรและกฎหมายเชื่อมโยง โดยเลือกขอบเขตตามประกาศรับสมัครรอบที่ใช้อ้างอิง",
    topics: [
      "พ.ร.บ. ศุลกากร พ.ศ. 2560: พิธีการศุลกากร การนำเข้า–ส่งออก การผ่านแดน อำนาจพนักงาน และบทกำหนดโทษ",
      "พ.ร.ก. พิกัดอัตราศุลกากร พ.ศ. 2530: หลักการจัดพิกัด อัตราอากร และการยกเว้นอากร",
      "กฎกระทรวงและระเบียบที่เกี่ยวข้องกับงานศุลกากร",
      "กฎหมายปกครอง กฎหมายล้มละลาย หรือกฎหมายฟื้นฟูกิจการ เมื่อกำหนดไว้ในหลักสูตรรอบนั้น",
    ],
  },
  {
    number: "02",
    title: "กรมศุลกากรและการค้าระหว่างประเทศ",
    emphasis: "35 ข้อ",
    summary:
      "ความเข้าใจภารกิจของหน่วยงานและบริบทการเคลื่อนย้ายสินค้าในระบบการค้าระหว่างประเทศ",
    topics: [
      "โครงสร้าง ภารกิจ วิสัยทัศน์ และนโยบายของกรมศุลกากร",
      "พื้นฐานการค้าระหว่างประเทศ",
      "โลจิสติกส์และกระบวนการเคลื่อนย้ายสินค้า",
    ],
  },
  {
    number: "03",
    title: "คณิตศาสตร์ประยุกต์",
    emphasis: "5 ข้อ",
    summary: "โจทย์คำนวณพื้นฐานที่เกี่ยวข้องกับการวิเคราะห์ปริมาณและสัดส่วน",
    topics: [
      "ร้อยละและการเปรียบเทียบสัดส่วน",
      "การคำนวณปริมาณ น้ำหนัก และค่าเฉลี่ย",
    ],
  },
  {
    number: "04",
    title: "ภาษาอังกฤษ",
    emphasis: "80 ข้อ",
    summary:
      "ฝึกภาษาอังกฤษที่เกี่ยวข้องกับการอ่านและทำความเข้าใจข้อความในบริบทการทำงาน",
    topics: [
      "ไวยากรณ์และโครงสร้างประโยค (Structure)",
      "คำศัพท์ (Vocabulary)",
      "การอ่านจับใจความ (Reading Comprehension)",
    ],
  },
];

export default function CustomsOfficerExamOverviewPage() {
  return (
    <main className="min-h-screen bg-slate-950 px-4 py-8 text-white sm:px-6 lg:px-8">
      <div className="mx-auto max-w-6xl">
        <nav className="mb-8 flex items-center justify-between gap-4">
          <Link href="/dashboard" className="text-sm text-slate-300 hover:text-amber-400">
            ← กลับ Dashboard
          </Link>
          <span className="text-sm font-semibold tracking-wider text-amber-400">
            CUSTOMS ADMISSION
          </span>
        </nav>

        <header className="rounded-3xl border border-slate-800 bg-[#111D32] p-6 sm:p-10">
          <p className="text-sm font-semibold uppercase tracking-[0.18em] text-amber-400">
            ภาค ข · ความรู้เฉพาะตำแหน่ง
          </p>
          <h1 className="mt-4 max-w-4xl text-3xl font-bold leading-tight sm:text-5xl">
            นักวิชาการศุลกากรปฏิบัติการ
          </h1>
          <p className="mt-4 max-w-3xl leading-7 text-slate-300">
            ภาพรวมหมวดเนื้อหาสำหรับเตรียมสอบ โดยต้องปรับรายละเอียดและสัดส่วนให้ตรงกับประกาศรับสมัครรอบที่ใช้อ้างอิง
          </p>

          <div className="mt-8 grid gap-4 sm:grid-cols-2">
            <div className="rounded-2xl border border-slate-700 bg-slate-900/60 p-5">
              <p className="text-sm text-slate-400">โครงสร้างเบื้องต้นตามข้อมูลที่ระบุ</p>
              <p className="mt-2 text-3xl font-bold text-amber-400">200 ข้อ</p>
            </div>
            <div className="rounded-2xl border border-slate-700 bg-slate-900/60 p-5">
              <p className="text-sm text-slate-400">คะแนนรวมเบื้องต้น</p>
              <p className="mt-2 text-3xl font-bold text-amber-400">200 คะแนน</p>
            </div>
          </div>

          <p className="mt-5 text-sm leading-6 text-amber-200">
            หมายเหตุ: สัดส่วนนี้เป็นโครงร่างชุดฝึกหัดที่เลือกไว้ ไม่ใช่สัดส่วนทางการของประกาศรับสมัคร
            ต้องตรวจประกาศของรอบสอบก่อนนำไปใช้อ้างอิง
          </p>
        </header>

        <section id="subjects" className="mt-10">
          <div className="mb-5">
            <h2 className="text-2xl font-bold">หมวดเนื้อหาที่ใช้เตรียมสอบ</h2>
            <p className="mt-2 text-sm text-slate-400">
              หัวข้อและน้ำหนักอาจเปลี่ยนแปลงได้ตามหลักสูตรสอบแต่ละรอบ
            </p>
          </div>

          <div className="grid gap-5">
            {subjects.map((subject) => (
              <article
                key={subject.number}
                className="rounded-2xl border border-slate-800 bg-[#111D32] p-6 sm:p-8"
              >
                <div className="flex flex-wrap items-start justify-between gap-3">
                  <div className="flex items-start gap-4">
                    <span className="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl bg-amber-400 font-bold text-slate-950">
                      {subject.number}
                    </span>
                    <div>
                      <h3 className="text-xl font-bold">{subject.title}</h3>
                      <p className="mt-1 text-sm text-slate-400">{subject.summary}</p>
                    </div>
                  </div>
                  <span className="rounded-full border border-amber-500/40 px-3 py-1 text-xs text-amber-300">
                    {subject.emphasis}
                  </span>
                </div>

                <ul className="mt-6 grid gap-3 sm:grid-cols-2">
                  {subject.topics.map((topic) => (
                    <li
                      key={topic}
                      className="rounded-xl border border-slate-700/80 bg-slate-900/40 p-4 text-sm leading-6 text-slate-200"
                    >
                      {topic}
                    </li>
                  ))}
                </ul>

                {subject.number === "04" && (
                  <p className="mt-4 text-sm leading-6 text-slate-400">
                    สัดส่วนภาษาอังกฤษ 80 ข้อนี้เป็นการจัดทำชุดฝึกหัดตามโครงร่างที่เลือก
                  </p>
                )}
              </article>
            ))}
          </div>
        </section>

        <aside className="mt-8 rounded-2xl border border-sky-900 bg-sky-950/40 p-5 text-sm leading-6 text-sky-100">
          ชุดนี้เป็นข้อสอบฝึกหัดต้นฉบับ ไม่ใช่ข้อสอบจริงหรือสัดส่วนทางการ
          แหล่งกฎหมายและข้อเท็จจริงบางข้อยังรอตรวจทาน
        </aside>

        <footer className="mt-8 flex flex-wrap gap-4 border-t border-slate-800 pt-6">
          <Link
            href="/exams/customs-officer/practice"
            className="rounded-xl bg-amber-400 px-5 py-3 font-semibold text-slate-950 hover:bg-amber-300"
          >
            เริ่มทำข้อสอบ
          </Link>
          <Link
            href="/dashboard"
            className="rounded-xl border border-slate-600 px-5 py-3 text-slate-200 hover:border-amber-400"
          >
            กลับ Dashboard
          </Link>
          <Link
            href="/"
            className="rounded-xl border border-slate-600 px-5 py-3 text-slate-200 hover:border-amber-400"
          >
            กลับหน้าหลัก
          </Link>
        </footer>
      </div>
    </main>
  );
}
