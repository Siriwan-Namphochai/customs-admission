import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import {
  createTopicGroupMap,
  customsExamSetId,
  stableUuid,
  topicGroupKey,
} from "./customs-exam-utils.mjs";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const examSetId = customsExamSetId;
const files = [
  "customs-officer-practice-law.json",
  "customs-officer-practice-english.json",
  "customs-officer-practice-customs-math.json",
];
const topicGroups = JSON.parse(
  readFileSync(
    path.join(root, "src", "data", "customs-officer-topic-groups.json"),
    "utf8"
  )
);
const expectedCategoryCounts = {
  law: 80,
  english: 80,
  customs_trade: 35,
  math: 5,
};

function sqlLiteral(value) {
  return `'${String(value).replaceAll("'", "''")}'`;
}

const sourceItems = files.flatMap((file) => {
  const filePath = path.join(root, "src", "data", file);
  const items = JSON.parse(readFileSync(filePath, "utf8"));
  if (!Array.isArray(items)) {
    throw new Error(`${file} must contain a JSON array`);
  }
  return items;
});

if (sourceItems.length !== 200) {
  throw new Error(`Expected 200 questions; found ${sourceItems.length}`);
}

const topicGroupMap = createTopicGroupMap(topicGroups);
const sourceTopicKeys = new Set(
  sourceItems.map((item) => topicGroupKey(item.category, item.topic))
);
for (const key of topicGroupMap.keys()) {
  if (!sourceTopicKeys.has(key)) {
    throw new Error(`Topic group mapping does not match the question bank`);
  }
}

const ids = new Set();
const prompts = new Set();
const categoryCounts = {};
const payload = sourceItems.map((item, index) => {
  if (ids.has(item.id)) {
    throw new Error(`Duplicate question ID: ${item.id}`);
  }
  ids.add(item.id);

  if (
    !Array.isArray(item.choices) ||
    item.choices.length !== 4 ||
    new Set(item.choices.map((choice) => choice.label)).size !== 4 ||
    ["A", "B", "C", "D"].some(
      (label) => !item.choices.some((choice) => choice.label === label)
    ) ||
    new Set(
      item.choices.map((choice) =>
        typeof choice.text === "string" ? choice.text.trim().toLowerCase() : ""
      )
    ).size !== 4 ||
    item.choices.filter((choice) => choice.label === item.correctAnswer).length !== 1
  ) {
    throw new Error(`${item.id} must have four choices and one correct answer`);
  }

  if (
    !item.question?.trim() ||
    !item.explanation?.trim() ||
    /\?{2,}/.test(item.explanation)
  ) {
    throw new Error(`${item.id} is missing question text or explanation`);
  }

  const promptKey = item.question.trim().toLowerCase().replace(/\s+/g, " ");
  if (prompts.has(promptKey)) {
    throw new Error(`${item.id} repeats a question prompt`);
  }
  prompts.add(promptKey);

  if (
    typeof item.topic !== "string" ||
    !topicGroupMap.has(topicGroupKey(item.category, item.topic)) ||
    typeof item.sourceTitle !== "string" ||
    !item.sourceTitle.trim() ||
    typeof item.sourceUrl !== "string" ||
    !(
      item.sourceCheckedAt === null ||
      /^\d{4}-\d{2}-\d{2}$/.test(item.sourceCheckedAt)
    )
  ) {
    throw new Error(`${item.id} has invalid source metadata`);
  }

  categoryCounts[item.category] = (categoryCounts[item.category] ?? 0) + 1;
  const questionId = stableUuid(`customs-practice-v1:${item.id}`);
  const sourceUrl = item.sourceUrl || "";
  const sourceStatus = item.sourceCheckedAt
    ? `ตรวจแหล่ง ${item.sourceCheckedAt}`
    : "ยังไม่ตรวจยืนยันแหล่งอ้างอิง";

  return {
    question_id: questionId,
    question_order: index + 1,
    category: item.category,
    question_text: item.question,
    explanation: item.explanation,
    reference_source: `${item.sourceTitle}${sourceUrl ? ` — ${sourceUrl}` : ""} (${sourceStatus})`,
    source_title: item.sourceTitle,
    source_url: sourceUrl,
    source_checked_at: item.sourceCheckedAt,
    choices: item.choices.map((choice) => ({
      choice_id: stableUuid(`customs-practice-v1:${item.id}:${choice.label}`),
      label: choice.label,
      text: choice.text,
      is_correct: choice.label === item.correctAnswer,
    })),
  };
});

for (const [category, expectedCount] of Object.entries(expectedCategoryCounts)) {
  if (categoryCounts[category] !== expectedCount) {
    throw new Error(
      `${category} should contain ${expectedCount} questions; found ${
        categoryCounts[category] ?? 0
      }`
    );
  }
}

const dataLiteral = sqlLiteral(JSON.stringify(payload));
const sql = `begin;

do $guard$
begin
  if exists (
    select 1
    from public.exam_attempts
    where exam_set_id = '${examSetId}'::uuid
  ) then
    raise exception 'Cannot reseed the practice exam after attempts exist; create a new exam version instead.';
  end if;
end;
$guard$;

insert into public.exam_sets (
  id,
  title,
  description,
  total_questions,
  duration_minutes,
  is_published,
  verification_status,
  source_url,
  source_checked_at,
  difficulty,
  open_to_approved_members
)
values (
  '${examSetId}'::uuid,
  'ชุดฝึกหัดนักวิชาการศุลกากรปฏิบัติการ ภาค ข',
  'ข้อสอบฝึกหัดต้นฉบับ 200 ข้อ ตามสัดส่วนเบื้องต้นที่เลือก ไม่ใช่ข้อสอบจริงหรือสัดส่วนทางการ แหล่งกฎหมายและข้อเท็จจริงบางรายการยังรอตรวจทาน',
  200,
  0,
  true,
  'unverified',
  null,
  null,
  'medium',
  true
)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  total_questions = excluded.total_questions,
  duration_minutes = excluded.duration_minutes,
  is_published = excluded.is_published,
  verification_status = excluded.verification_status,
  source_url = excluded.source_url,
  source_checked_at = excluded.source_checked_at,
  difficulty = excluded.difficulty,
  open_to_approved_members = excluded.open_to_approved_members;

create temporary table customs_exam_seed_payload (
  question_id uuid primary key,
  question_order integer not null,
  category text not null,
  question_text text not null,
  explanation text not null,
  reference_source text not null,
  source_title text not null,
  source_url text not null,
  source_checked_at date,
  choices jsonb not null
) on commit drop;

insert into customs_exam_seed_payload
select *
from jsonb_to_recordset(${dataLiteral}::jsonb) as item(
  question_id uuid,
  question_order integer,
  category text,
  question_text text,
  explanation text,
  reference_source text,
  source_title text,
  source_url text,
  source_checked_at date,
  choices jsonb
);

insert into public.questions (
  id,
  exam_set_id,
  question_text,
  explanation,
  reference_source,
  difficulty,
  question_order,
  category
)
select
  seed.question_id,
  '${examSetId}'::uuid,
  seed.question_text,
  seed.explanation,
  seed.reference_source,
  'medium',
  seed.question_order,
  seed.category
from customs_exam_seed_payload seed
on conflict (id) do update set
  exam_set_id = excluded.exam_set_id,
  question_text = excluded.question_text,
  explanation = excluded.explanation,
  reference_source = excluded.reference_source,
  difficulty = excluded.difficulty,
  question_order = excluded.question_order,
  category = excluded.category;

insert into public.choices (
  id,
  question_id,
  choice_label,
  choice_text,
  is_correct
)
select
  (choice.value ->> 'choice_id')::uuid,
  seed.question_id,
  choice.value ->> 'label',
  choice.value ->> 'text',
  (choice.value ->> 'is_correct')::boolean
from customs_exam_seed_payload seed
cross join lateral jsonb_array_elements(seed.choices) as choice(value)
on conflict (id) do update set
  question_id = excluded.question_id,
  choice_label = excluded.choice_label,
  choice_text = excluded.choice_text,
  is_correct = excluded.is_correct;

insert into public.question_references (
  question_id,
  source_title,
  source_url,
  published_date,
  checked_at,
  note
)
select
  seed.question_id,
  seed.source_title,
  nullif(seed.source_url, ''),
  null,
  seed.source_checked_at,
  'Reference page checked; original practice question, not an official exam item.'
from customs_exam_seed_payload seed
where seed.source_checked_at is not null
  and not exists (
    select 1
    from public.question_references qr
    where qr.question_id = seed.question_id
      and qr.source_title = seed.source_title
      and qr.source_url is not distinct from nullif(seed.source_url, '')
  );

commit;
`;

const outputDirectory = path.join(root, "supabase", "migrations");
mkdirSync(outputDirectory, { recursive: true });
const outputPath = path.join(
  outputDirectory,
  "20261224180000_seed_customs_practice_exam.sql"
);
writeFileSync(outputPath, sql, "utf8");
console.log(`Generated ${path.relative(root, outputPath)} with ${payload.length} questions.`);
