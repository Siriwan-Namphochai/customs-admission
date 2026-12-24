begin;

alter table public.questions
  add column if not exists topic text,
  add column if not exists topic_group text;

alter table public.exam_attempts
  add column if not exists question_count integer not null default 200,
  add column if not exists topic_group text,
  drop constraint if exists exam_attempts_question_count_check,
  add constraint exam_attempts_question_count_check
    check (question_count between 1 and 200);

create table if not exists public.exam_attempt_questions (
  attempt_id uuid not null references public.exam_attempts(id) on delete cascade,
  question_id uuid not null references public.questions(id) on delete restrict,
  question_order integer not null check (question_order > 0),
  primary key (attempt_id, question_id),
  unique (attempt_id, question_order)
);

create index if not exists exam_attempt_questions_attempt_order_idx
  on public.exam_attempt_questions (attempt_id, question_order);

alter table public.exam_attempt_questions enable row level security;

revoke all on table public.exam_attempt_questions
  from public, anon, authenticated;
grant select on table public.exam_attempt_questions to authenticated;

drop policy if exists exam_attempt_questions_read_own
  on public.exam_attempt_questions;
create policy exam_attempt_questions_read_own
  on public.exam_attempt_questions for select to authenticated
  using (
    exists (
      select 1
      from public.exam_attempts ea
      where ea.id = attempt_id
        and ea.user_id = (select auth.uid())
    )
  );

grant select (topic, topic_group)
  on table public.questions to authenticated;

with topic_payload as (
  select *
  from jsonb_to_recordset('[{"question_id":"c7c33815-30b8-59b8-8f7c-c93ae1f921d3","topic":"กรอบกฎหมายศุลกากร","topic_group":"law-customs-act"},{"question_id":"02dd3bd6-844f-5a4d-9047-b61e70f891a1","topic":"พระราชบัญญัติศุลกากร","topic_group":"law-customs-act"},{"question_id":"90a6bb3e-10da-53ed-9bce-495aeabdcd74","topic":"เขตศุลกากร","topic_group":"law-customs-act"},{"question_id":"a56d9537-6d2c-5a96-bb76-b36c8622a4a3","topic":"การนำเข้า","topic_group":"law-customs-act"},{"question_id":"def52f5d-38d6-5315-9e54-225f99d5728d","topic":"การส่งออก","topic_group":"law-customs-act"},{"question_id":"6fd39570-6c89-5a03-b026-49e3cd8e9fbd","topic":"คลังสินค้าทัณฑ์บน","topic_group":"law-customs-act"},{"question_id":"d113817a-a26d-54b6-a2bf-f4577d991d3d","topic":"ดุลพินิจ","topic_group":"law-related"},{"question_id":"7b5ec848-4307-58b3-9a7a-e27b3ae4ef62","topic":"อำนาจทางปกครอง","topic_group":"law-customs-act"},{"question_id":"516e5083-b85d-589b-8f07-584a153ff152","topic":"GIR 1","topic_group":"law-tariff"},{"question_id":"eb1fce52-686c-5bec-8113-af8e19fb36b8","topic":"ลำดับการตีความ","topic_group":"law-tariff"},{"question_id":"e67ac149-0011-589d-bb26-a0b162e5692d","topic":"GIR 2(a)","topic_group":"law-tariff"},{"question_id":"364c454a-7f8c-555a-b2bf-9cfa004fea09","topic":"GIR 2(a) ชิ้นประกอบ","topic_group":"law-tariff"},{"question_id":"78187fae-0fdb-53f5-a95f-332377367dee","topic":"GIR 2(b)","topic_group":"law-tariff"},{"question_id":"62735c7e-dade-59e4-ad62-cbab0c4d128a","topic":"GIR 2(b) วัสดุผสม","topic_group":"law-tariff"},{"question_id":"c6cfc1eb-a6f4-5599-9b53-71ebc9696030","topic":"GIR 3(a)","topic_group":"law-tariff"},{"question_id":"503bd3c1-2be0-553b-b29d-331235d9cd42","topic":"GIR 3(a) หลักเกณฑ์เฉพาะ","topic_group":"law-tariff"},{"question_id":"116a4566-4c0a-53e9-9bc2-c5924999e030","topic":"GIR 3(b)","topic_group":"law-tariff"},{"question_id":"ad8bb727-7058-5398-9103-d27f8a5aa147","topic":"GIR 3(c)","topic_group":"law-tariff"},{"question_id":"8d60c398-881f-5858-bc2a-759cb7b48ac0","topic":"GIR 4","topic_group":"law-tariff"},{"question_id":"c4f5a0fd-35d4-54ec-b3a0-7c4b9dac399a","topic":"GIR 5","topic_group":"law-tariff"},{"question_id":"b5da3154-3e23-510e-a319-f3dc4b826ad7","topic":"GIR 6","topic_group":"law-tariff"},{"question_id":"948987ed-32df-5a04-bfbd-e457bdc47132","topic":"หมายเหตุตอน","topic_group":"law-tariff"},{"question_id":"c219ff93-ec28-58b8-a457-beb3fb06fe19","topic":"หมายเหตุหมวด","topic_group":"law-tariff"},{"question_id":"88ec0f14-31b1-5f74-8a73-694aea0eeecd","topic":"ของวัสดุผสม","topic_group":"law-tariff"},{"question_id":"8e9b3c86-e001-56a9-a8b4-8da8a505d641","topic":"เครื่องจักร","topic_group":"law-tariff"},{"question_id":"2a6a5de5-b4b2-5f15-82d2-c4e09af6624d","topic":"ชุดของ","topic_group":"law-tariff"},{"question_id":"96f79ea6-5af4-58ab-b57c-291e27d606ae","topic":"เอกสารจำแนก","topic_group":"law-tariff"},{"question_id":"bc2f2de9-a47a-50aa-8e78-9eb95f89af09","topic":"คำวินิจฉัยล่วงหน้า","topic_group":"law-tariff"},{"question_id":"831b95f4-5672-599a-87e7-14482c1818e7","topic":"มูลค่าศุลกากร","topic_group":"law-tariff"},{"question_id":"5dac2309-8860-5f43-9678-a9c41a454097","topic":"มูลค่าธุรกรรม","topic_group":"law-tariff"},{"question_id":"b810e8b9-9d20-5aec-b4e3-b2b6a9b34f31","topic":"เงื่อนไขธุรกรรม","topic_group":"law-tariff"},{"question_id":"d8405a21-078e-59e8-9f40-10051e79c87e","topic":"ความสัมพันธ์ผู้ซื้อขาย","topic_group":"law-tariff"},{"question_id":"b3e52f6a-def5-5d87-98bd-1d90ecb1b214","topic":"รายการที่ปรับเพิ่ม","topic_group":"law-tariff"},{"question_id":"bb5486be-ea42-55ce-8c08-0546aa0040f6","topic":"การหักรายการ","topic_group":"law-tariff"},{"question_id":"9386f2bb-3bea-572d-a54e-6bfa44693f5e","topic":"ค่าขนส่งและประกัน","topic_group":"law-tariff"},{"question_id":"1b57439d-80c0-5aca-b1aa-85f558cfbd83","topic":"สกุลเงิน","topic_group":"law-tariff"},{"question_id":"285ccf12-ab18-5584-9344-cbff72d5714a","topic":"วิธีสำรอง","topic_group":"law-tariff"},{"question_id":"f6016132-6aab-5f8d-a859-8d6c1a44fcfd","topic":"สินค้าคล้ายกัน","topic_group":"law-tariff"},{"question_id":"7aef12dc-bfc2-5bf0-90a2-95b2c4c2a83c","topic":"วิธีหักมูลค่า","topic_group":"law-tariff"},{"question_id":"5d8b5aa0-773e-5cf0-91bf-4f0278962802","topic":"royalty","topic_group":"law-tariff"},{"question_id":"004f43bb-f296-5ee9-bf3c-73cc584abe00","topic":"เอกสารมูลค่า","topic_group":"law-tariff"},{"question_id":"816f053c-b6c8-5a6d-a45e-8abea53433b3","topic":"รายการนำเข้า","topic_group":"law-customs-act"},{"question_id":"62f09922-5468-5241-ae79-166297658f77","topic":"บัญชีราคาสินค้า","topic_group":"law-customs-act"},{"question_id":"34f00c4e-e62c-5730-be6c-58d959eca55e","topic":"การตรวจสินค้า","topic_group":"law-customs-act"},{"question_id":"2a9c9708-0ec5-5aed-b956-073ba5cf5628","topic":"การปล่อยสินค้า","topic_group":"law-customs-act"},{"question_id":"a72c4aaa-6921-5583-80f7-c46c460436df","topic":"การประเมินอากร","topic_group":"law-customs-act"},{"question_id":"a1486cb6-6748-5b4c-b649-fb4941740821","topic":"การชำระอากร","topic_group":"law-customs-act"},{"question_id":"0507b513-e9f7-515d-aaf4-665d05b51f66","topic":"หลักประกัน","topic_group":"law-customs-act"},{"question_id":"dc4e24b0-a84d-5e67-92d1-053b4c2cfbb0","topic":"ตรวจปลายทาง","topic_group":"law-customs-act"},{"question_id":"d192b9fe-0b93-57f9-9804-88cc4a029b62","topic":"แก้ไขรายการ","topic_group":"law-customs-act"},{"question_id":"e66ba7c6-4a66-5f9c-b8b5-029d35e97eb2","topic":"ระบบอิเล็กทรอนิกส์","topic_group":"law-customs-act"},{"question_id":"ab7eea30-a8d1-5788-a67c-58f2e8f72047","topic":"เอกสารควบคุม","topic_group":"law-customs-act"},{"question_id":"9f6d0334-b172-57dc-8e80-e2515b27522b","topic":"อุทธรณ์","topic_group":"law-related"},{"question_id":"9434186c-2ce7-57af-a7fa-4f8214242a86","topic":"คำสั่งมีเหตุผล","topic_group":"law-related"},{"question_id":"435eb64b-8d3c-5eb6-b22a-4efb96ef1608","topic":"หลักสัดส่วน","topic_group":"law-related"},{"question_id":"c46908c4-1874-53d6-8b2b-c7de95bf21c5","topic":"ความเสมอภาค","topic_group":"law-related"},{"question_id":"6a405e7b-9de2-5993-8e44-ed771e56490a","topic":"ความเชื่อมั่นอันควร","topic_group":"law-related"},{"question_id":"da21b3eb-573e-532c-b8a1-52cafe3b1f8b","topic":"การรับฟังผู้เกี่ยวข้อง","topic_group":"law-related"},{"question_id":"05ae02e3-83de-55a2-a4a7-feb8f9df9800","topic":"ความลับทางการค้า","topic_group":"law-related"},{"question_id":"d8eb67dd-83fa-5ecb-b560-72ebedd85899","topic":"แหล่งกำเนิดสินค้า","topic_group":"law-customs-regulations"},{"question_id":"a127d1ee-2d77-5f3f-bc28-9c6250ba0245","topic":"กฎกำเนิดภาคต้น","topic_group":"law-customs-regulations"},{"question_id":"b30769a7-94e5-5aa5-b0da-6a27d6fd61d8","topic":"แปรสภาพเพียงพอ","topic_group":"law-customs-regulations"},{"question_id":"d6495837-024e-5ff6-b476-1584797aef75","topic":"หนังสือรับรองกำเนิด","topic_group":"law-customs-regulations"},{"question_id":"824532ab-5adc-5c0f-bda3-73b71568e82c","topic":"การส่งตรง","topic_group":"law-customs-regulations"},{"question_id":"d07ec99c-781a-5b97-8ead-2f8a729cd196","topic":"ขอคืนอากร","topic_group":"law-customs-act"},{"question_id":"dea2134a-7d24-5b34-b5c5-f94391719687","topic":"สิทธิอากรพิเศษ","topic_group":"law-tariff"},{"question_id":"e22eabcb-751f-562c-9260-6cd80f72f8de","topic":"อุทธรณ์พิกัด","topic_group":"law-tariff"},{"question_id":"630219bd-500c-5d34-8513-41d2b792f937","topic":"เก็บเอกสาร","topic_group":"law-customs-act"},{"question_id":"adbe7817-1a26-513c-accf-e23de21d3dcc","topic":"เอกสารธุรกิจ","topic_group":"law-customs-regulations"},{"question_id":"b19c0b2b-6422-5333-a961-7c4ba14e484d","topic":"การเปิดเผยเอกสาร","topic_group":"law-related"},{"question_id":"23f848cc-2aa4-5791-b8ff-667936d5a52d","topic":"ความรับผิด","topic_group":"law-customs-act"},{"question_id":"d62aca3d-b0ea-5893-a952-495461b0cea3","topic":"บริหารความเสี่ยง","topic_group":"law-customs-regulations"},{"question_id":"1164b523-a90b-5ee4-a385-58fb200f85ad","topic":"ข้อมูลล่วงหน้า","topic_group":"law-customs-regulations"},{"question_id":"bb49d7a4-4b0f-5aed-ab40-454912e314bf","topic":"การส่งกลับหรือกำจัด","topic_group":"law-customs-act"},{"question_id":"6528af60-011a-5e4d-8b71-3da566f08f76","topic":"สินค้าห้ามและกำกัด","topic_group":"law-customs-regulations"},{"question_id":"b2d47846-7185-5e39-badd-4edf63ca8c83","topic":"ทรัพย์สินทางปัญญา","topic_group":"law-related"},{"question_id":"a1199577-6e40-52cd-b93c-63e1489ed264","topic":"ของอันตราย","topic_group":"law-related"},{"question_id":"a420b637-f276-5855-be7a-8d06544ecca4","topic":"ส่งออกชั่วคราว","topic_group":"law-customs-act"},{"question_id":"471e69db-5615-5aff-bf11-37002550076a","topic":"การผ่านแดน","topic_group":"law-customs-act"},{"question_id":"541e81bd-450d-521e-a73d-a6cb5af8a773","topic":"ติดตามกฎหมาย","topic_group":"law-customs-regulations"},{"question_id":"f7afe342-7828-5091-b32b-c0033c2b3a63","topic":"Subject-verb agreement","topic_group":"english-structure"},{"question_id":"07862894-859b-580a-997e-8834095c69d7","topic":"Present perfect","topic_group":"english-structure"},{"question_id":"3930db28-851b-5855-8de6-8d7e84712367","topic":"Passive voice","topic_group":"english-structure"},{"question_id":"bb1cb79b-af46-5604-91dc-9febd8da7bdc","topic":"Third conditional","topic_group":"english-structure"},{"question_id":"f7a2f2c0-36e4-52f0-ab85-f164a9cd8868","topic":"Relative clauses","topic_group":"english-structure"},{"question_id":"8ba86d00-56cf-5468-8937-1460fccdbdcb","topic":"Gerunds and infinitives","topic_group":"english-structure"},{"question_id":"39e500e9-ae54-5bad-a8c2-22b67f7c0c02","topic":"Modal verbs","topic_group":"english-structure"},{"question_id":"ca8318bf-831a-5865-ba26-a81f6b52ae90","topic":"Reported speech","topic_group":"english-structure"},{"question_id":"39afb671-50ee-5583-9ed5-a28434c277fe","topic":"Articles","topic_group":"english-structure"},{"question_id":"379078ff-dfff-5fb1-bfc2-9089998a02f1","topic":"Prepositions","topic_group":"english-structure"},{"question_id":"c4779f72-8e3d-59b8-9f00-4820f84b2f05","topic":"Concessive clauses","topic_group":"english-structure"},{"question_id":"bb75b9ee-ef34-59f4-8c57-d43d4f35f624","topic":"Comparatives","topic_group":"english-structure"},{"question_id":"7983c00e-3810-55b3-a9e2-6e8589627ad0","topic":"Conditionals","topic_group":"english-structure"},{"question_id":"b05ea93d-942e-5df7-bde3-d5450f41e9c0","topic":"Adverbs","topic_group":"english-structure"},{"question_id":"5476b7ee-7e52-5a20-bb4f-7a0f8b846625","topic":"Question tags","topic_group":"english-structure"},{"question_id":"b0b89431-7637-563e-9fd9-175c55b14521","topic":"Past perfect","topic_group":"english-structure"},{"question_id":"04651ebd-9664-552f-841f-f45f0651b973","topic":"Infinitives","topic_group":"english-structure"},{"question_id":"201e1b44-6e08-5d11-ae00-84dc8ae599a2","topic":"Countable nouns","topic_group":"english-structure"},{"question_id":"26f62b8c-c744-5a81-b158-80fd5d68269b","topic":"Inversion","topic_group":"english-structure"},{"question_id":"1d916163-a2c9-5a6f-8017-9ff8328bb8c4","topic":"Result clauses","topic_group":"english-structure"},{"question_id":"06fa3445-b989-562e-afa4-1c580d73b8eb","topic":"Indirect questions","topic_group":"english-structure"},{"question_id":"244d84ce-bf48-52e7-8435-a0adaf937ed8","topic":"Parallel structure","topic_group":"english-structure"},{"question_id":"7ed5123a-19eb-5153-a8aa-83dfe7508587","topic":"Phrasal verbs","topic_group":"english-structure"},{"question_id":"6ffcc20a-4d74-5c7e-8dac-701e9e39c2e4","topic":"Verb patterns","topic_group":"english-structure"},{"question_id":"22af56d7-9375-5364-bd25-702e62a265a1","topic":"Present continuous","topic_group":"english-structure"},{"question_id":"f1c5fb3d-0567-5ab3-b8ac-9efc571a7a97","topic":"Defining relative clauses","topic_group":"english-structure"},{"question_id":"c74108c8-c2fc-5ff1-9edc-af8a3d5112ea","topic":"Verb collocations","topic_group":"english-structure"},{"question_id":"7f6a57a4-7d1c-55f9-82bb-7d680abe7d49","topic":"Quantifiers","topic_group":"english-structure"},{"question_id":"522fb04c-f286-5f08-b796-77716b01b554","topic":"Adjective collocations","topic_group":"english-structure"},{"question_id":"0dfbb639-ee09-5a7a-8029-5c6a3f0b4387","topic":"Cleft sentences","topic_group":"english-structure"},{"question_id":"ed5df9ec-c773-5b52-b4df-31243e0d81c4","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"c681d364-de84-509e-b87e-c9538ae96818","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"63805379-c3aa-508e-b1c2-4812f5708488","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"c94c2330-5c4c-556e-968c-0b1620387358","topic":"Trade vocabulary","topic_group":"english-vocabulary"},{"question_id":"995b9a5a-acf6-5d4e-8d12-d535f245ed12","topic":"Trade vocabulary","topic_group":"english-vocabulary"},{"question_id":"daccd83b-c11b-5631-b806-ad2502c3f007","topic":"Workplace vocabulary","topic_group":"english-vocabulary"},{"question_id":"27a07231-8242-5ea8-b63a-55aa03311618","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"e0c33981-7243-5c47-a44c-622f88e9d44a","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"1b81463e-14b1-5b4f-9cfb-8c70a6dba4e2","topic":"Trade vocabulary","topic_group":"english-vocabulary"},{"question_id":"05b8ef01-e11c-582d-a9e9-08612a57fdb3","topic":"Workplace vocabulary","topic_group":"english-vocabulary"},{"question_id":"fe0ae1b1-9dd6-59d1-90ab-0539ca144013","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"f11b64f1-3cb2-52b7-96f7-84636f104e0b","topic":"Time expressions","topic_group":"english-vocabulary"},{"question_id":"9591a7f0-4040-542c-98a6-fd751d3e4107","topic":"Trade vocabulary","topic_group":"english-vocabulary"},{"question_id":"b08babde-943d-596c-a028-ef0658195391","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"6c9042f4-113c-58da-819d-236b1668fe0d","topic":"Workplace vocabulary","topic_group":"english-vocabulary"},{"question_id":"166430b7-7e8f-5ed4-b37a-99515e3e4a4d","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"3af020c5-49d5-526a-b7ac-e876d3976126","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"2ebcf6b6-a781-5bff-9b24-92e2d8eefe5c","topic":"Places and directions","topic_group":"english-vocabulary"},{"question_id":"77873bf2-9e80-5811-97f4-ad022b51d182","topic":"Time expressions","topic_group":"english-vocabulary"},{"question_id":"73bf084a-d201-5f6b-bfe2-8a20c9cf9758","topic":"Trade vocabulary","topic_group":"english-vocabulary"},{"question_id":"ac5de512-d098-544b-8d62-8b073ae62dca","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"6ba8d6cb-e9d4-56a9-a3d2-72f427ffe355","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"7d9dc7ac-6edf-53b5-973b-a6ebd24a6918","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"60d7000a-3aa8-503a-b4d4-185b0ed5c570","topic":"Administrative vocabulary","topic_group":"english-vocabulary"},{"question_id":"3888d102-3f27-568d-aa33-d019a0c6983b","topic":"Eligibility vocabulary","topic_group":"english-vocabulary"},{"question_id":"d1ee3509-b551-5214-91b7-ec95ddd4480b","topic":"Reading comprehension - main idea","topic_group":"english-reading"},{"question_id":"5b36ae25-b2c8-5c92-98c2-057e40011b40","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"f1cd17dd-3e93-55ea-be43-5bbb9f03b7b5","topic":"Reading comprehension - inference","topic_group":"english-reading"},{"question_id":"77b810f2-5ba8-5528-834c-cf689fdcbba5","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"82e38a41-db7e-57dd-8513-2fa73c2884f7","topic":"Reading comprehension - purpose","topic_group":"english-reading"},{"question_id":"7639ae5a-f235-5f9b-8b21-9f97796a7b9f","topic":"Reading comprehension - main idea","topic_group":"english-reading"},{"question_id":"4fca7d59-3fb3-55a1-bfc5-2e2a04435f9a","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"ec9f3ac3-2a08-5292-b51d-014edb12c2e1","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"0c1f1211-5bb9-562a-90c2-be2484d9fe2f","topic":"Reading comprehension - inference","topic_group":"english-reading"},{"question_id":"4810d316-8b2d-51a1-91db-dfb735c8118a","topic":"Reading comprehension - vocabulary in context","topic_group":"english-reading"},{"question_id":"c2201886-ff21-5585-8130-2f7e661dfece","topic":"Reading comprehension - main idea","topic_group":"english-reading"},{"question_id":"7dceb360-fbba-5020-9696-c32e644dc81c","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"b2bdff73-ccd3-5528-a5a2-f21796245478","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"675df7b2-be43-5a62-b4d9-da195f7b266a","topic":"Reading comprehension - inference","topic_group":"english-reading"},{"question_id":"65fdbe1d-c152-56ba-a1c5-45eb5675924f","topic":"Reading comprehension - purpose","topic_group":"english-reading"},{"question_id":"858e9ff4-1476-501f-b431-8667f82917df","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"52794768-0099-5989-8398-5781f1ce4e47","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"977b73b2-9888-59c6-8e37-ce378a94c2b7","topic":"Reading comprehension - result","topic_group":"english-reading"},{"question_id":"da51bdc2-8a26-5538-a6be-461f00c01491","topic":"Reading comprehension - inference","topic_group":"english-reading"},{"question_id":"e3f6ac81-a3f0-5382-b82f-6bf6db4f4d6d","topic":"Reading comprehension - vocabulary in context","topic_group":"english-reading"},{"question_id":"e110ffb7-316f-5608-85d6-dda2b42e0338","topic":"Reading comprehension - purpose","topic_group":"english-reading"},{"question_id":"49a04bf3-d53d-51a5-8226-bb5125580944","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"a648b921-1f7d-5fd2-b768-4b6a5adaf7c0","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"f1c238ea-06de-5c7c-95db-688883d8c890","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"fa4f2198-3302-57ec-ac38-97c06a8ae598","topic":"Reading comprehension - detail","topic_group":"english-reading"},{"question_id":"a3be42eb-956a-51cc-8a6d-d4c2a6c894df","topic":"บทบาทกรมศุลกากร","topic_group":"customs-department"},{"question_id":"e8087cd5-5d5a-5776-bf93-7107a7ec566e","topic":"การสำแดงสินค้า","topic_group":"customs-department"},{"question_id":"1477a29d-ed42-58aa-86f9-abaa62c2e203","topic":"พิกัดอัตราศุลกากร","topic_group":"international-trade"},{"question_id":"72d0b93e-6862-54e6-bed5-b7edbfd19e0a","topic":"การจำแนกสินค้า","topic_group":"international-trade"},{"question_id":"a44d5dcb-4d56-5263-8235-949e914907f8","topic":"การประเมินราคา","topic_group":"international-trade"},{"question_id":"12740df6-0658-5d3b-bbf7-7d12b8ffef58","topic":"แหล่งกำเนิดสินค้า","topic_group":"international-trade"},{"question_id":"caf873f7-1c30-529e-b86c-8c353b9ab0a8","topic":"ใบรับรองถิ่นกำเนิด","topic_group":"international-trade"},{"question_id":"19294da3-6d8d-5442-a39e-ef6a2bed6c58","topic":"การตรวจปล่อยสินค้า","topic_group":"customs-department"},{"question_id":"18af7611-ab20-5c5a-bf89-b67ea54e59d9","topic":"กรอบความปลอดภัยทางการค้า","topic_group":"customs-department"},{"question_id":"a18a3b74-defb-58e1-b35f-b1cce9e1dbd0","topic":"ผู้ประกอบการระดับสูง","topic_group":"customs-department"},{"question_id":"0ba769dd-ee0a-5457-8588-97570dab06e5","topic":"ข้อตกลงการค้า","topic_group":"international-trade"},{"question_id":"ee84e782-014e-5df5-a087-344273bec9bc","topic":"ใบแจ้งหนี้พาณิชย์","topic_group":"international-trade"},{"question_id":"c4258fea-0134-5305-a80a-5d730d46e24e","topic":"เอกสารการขนส่ง","topic_group":"international-trade"},{"question_id":"f1a633ef-319c-5ada-9292-7e61090dbfa5","topic":"เอกสารการขนส่งทางอากาศ","topic_group":"international-trade"},{"question_id":"f9a9524d-e4e2-52ca-83a9-32adb0046551","topic":"ใบรายการบรรจุ","topic_group":"international-trade"},{"question_id":"7fadda90-4805-53ca-b78b-36577d00846c","topic":"Incoterms","topic_group":"international-trade"},{"question_id":"ea925ca4-6fbe-5350-8a78-7b1270e3dafa","topic":"Incoterms FOB","topic_group":"international-trade"},{"question_id":"932517cf-590c-50e8-b06e-cebdac10b73d","topic":"Incoterms CIF","topic_group":"international-trade"},{"question_id":"fc34c6a3-9944-5d2b-92c9-9242e0c66476","topic":"Incoterms DAP","topic_group":"international-trade"},{"question_id":"99e08c0d-1ab6-5bd4-8820-5a03bb77922a","topic":"Logistics","topic_group":"logistics"},{"question_id":"d9534795-3039-535c-bd73-c2ccd1b8cfb1","topic":"Supply Chain","topic_group":"logistics"},{"question_id":"e7b10209-4679-5b41-a03d-30bcd000d77c","topic":"รูปแบบการขนส่ง","topic_group":"logistics"},{"question_id":"74da72cd-a9f5-5d23-a83b-53ee9cd83a81","topic":"Intermodal","topic_group":"logistics"},{"question_id":"54ce0307-4dc4-53bd-9505-4503618838ac","topic":"ตู้สินค้า","topic_group":"logistics"},{"question_id":"9bfa2c9e-d62e-55a0-ae14-8b496255f50c","topic":"คลังสินค้า","topic_group":"logistics"},{"question_id":"527ac8d8-6774-5165-9fac-1e3151d6b7ec","topic":"การจัดการสินค้าคงคลัง","topic_group":"logistics"},{"question_id":"195ae27e-390b-520b-8335-df5b50cd8271","topic":"Container Freight Station","topic_group":"logistics"},{"question_id":"5789aff4-c8df-52f5-ba80-0c21dfdf7808","topic":"การควบคุมด้วยบาร์โค้ด","topic_group":"customs-department"},{"question_id":"8a667773-007c-5889-9ef0-2cd7b1f4d9a2","topic":"ความปลอดภัยสินค้า","topic_group":"customs-department"},{"question_id":"d75d65da-acc8-52e6-bcaf-455a4744d620","topic":"การควบคุมสินค้า","topic_group":"customs-department"},{"question_id":"73150083-8475-5769-8962-8c787787f746","topic":"การประกันภัยการขนส่ง","topic_group":"logistics"},{"question_id":"bd8e751f-bf94-557f-b8df-6e1a5058fed5","topic":"ระบบดิจิทัล","topic_group":"customs-department"},{"question_id":"962e1cd9-68d7-5a10-b930-ecc2fba5cc74","topic":"ข้อมูลหลักก่อนส่งออก","topic_group":"logistics"},{"question_id":"af57f92a-3223-52f1-bb09-7b6e3cfaafb8","topic":"การบังคับใช้กฎหมาย","topic_group":"customs-department"},{"question_id":"27ba3c2e-20ac-59a7-ad3d-ee59fcaf8acb","topic":"อำนวยความสะดวกทางการค้า","topic_group":"customs-department"},{"question_id":"7908982e-b914-52ce-a1ea-08fe46eae59e","topic":"อัตราส่วน","topic_group":"math-ratio"},{"question_id":"adbcd3b3-0203-5e4e-88d8-a97b8024a4d4","topic":"เศษส่วนและปริมาณคงเหลือ","topic_group":"math-ratio"},{"question_id":"880101ba-a1ab-516e-ba30-a05610aacc12","topic":"อัตราและเวลา","topic_group":"math-calculation"},{"question_id":"35de5b00-5b36-59a1-98a9-3c480a8fc97b","topic":"ค่าเฉลี่ย","topic_group":"math-calculation"},{"question_id":"a257bf34-4976-5c63-9103-401aa641d574","topic":"เปอร์เซ็นต์คงเหลือ","topic_group":"math-ratio"}]'::jsonb) as item(
    question_id uuid,
    topic text,
    topic_group text
  )
)
update public.questions q
set
  topic = payload.topic,
  topic_group = payload.topic_group
from topic_payload payload
where q.id = payload.question_id
  and q.exam_set_id = 'f96c58d7-2e61-4d3e-80f3-066e9d8b2100'::uuid;

do $verify_topics$
begin
  if exists (
    select 1
    from public.questions q
    where q.exam_set_id = 'f96c58d7-2e61-4d3e-80f3-066e9d8b2100'::uuid
      and (q.topic is null or q.topic_group is null)
  ) then
    raise exception 'Could not assign a topic group to every practice question.';
  end if;
end;
$verify_topics$;

insert into public.exam_attempt_questions (
  attempt_id,
  question_id,
  question_order
)
select
  ea.id,
  q.id,
  q.question_order
from public.exam_attempts ea
join public.questions q on q.exam_set_id = ea.exam_set_id
where ea.exam_set_id = 'f96c58d7-2e61-4d3e-80f3-066e9d8b2100'::uuid
  and ea.status in ('in_progress', 'submitted')
on conflict (attempt_id, question_id) do nothing;

drop function if exists public.start_customs_exam(uuid, text);

create or replace function public.start_customs_exam(
  p_exam_set_id uuid,
  p_feedback_mode text,
  p_question_count integer default 200,
  p_topic_group text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user_id uuid := auth.uid();
  v_attempt_id uuid;
  v_available_count integer;
begin
  if v_user_id is null then
    raise exception using errcode = '42501', message = 'Authentication required';
  end if;

  if p_feedback_mode is null
    or p_feedback_mode not in ('per_question', 'after_exam') then
    raise exception using errcode = '22023', message = 'Invalid feedback mode';
  end if;

  if p_question_count is null
    or p_question_count < 1
    or p_question_count > 200 then
    raise exception using errcode = '22023', message = 'Invalid question count';
  end if;

  if not exists (
    select 1
    from public.exam_sets es
    where es.id = p_exam_set_id
      and es.is_published is true
      and (select public.can_access_exam(es.id))
  ) then
    raise exception using errcode = '42501', message = 'Exam is not available';
  end if;

  select count(*)::integer
    into v_available_count
  from public.questions q
  where q.exam_set_id = p_exam_set_id
    and (p_topic_group is null or q.topic_group = p_topic_group);

  if v_available_count < p_question_count then
    raise exception using errcode = '22023', message = 'Not enough questions in the selected topic';
  end if;

  select ea.id
    into v_attempt_id
  from public.exam_attempts ea
  where ea.user_id = v_user_id
    and ea.exam_set_id = p_exam_set_id
    and ea.status = 'in_progress'
    and ea.feedback_mode = p_feedback_mode
    and ea.question_count = p_question_count
    and ea.topic_group is not distinct from p_topic_group
  order by ea.started_at desc
  limit 1
  for update;

  if v_attempt_id is not null then
    return v_attempt_id;
  end if;

  update public.exam_attempts
  set status = 'cancelled'
  where user_id = v_user_id
    and exam_set_id = p_exam_set_id
    and status = 'in_progress';

  insert into public.exam_attempts (
    user_id,
    exam_set_id,
    feedback_mode,
    question_count,
    topic_group
  )
  values (
    v_user_id,
    p_exam_set_id,
    p_feedback_mode,
    p_question_count,
    p_topic_group
  )
  returning id into v_attempt_id;

  insert into public.exam_attempt_questions (
    attempt_id,
    question_id,
    question_order
  )
  select
    v_attempt_id,
    selected.id,
    row_number() over (order by selected.shuffle_order)::integer
  from (
    select q.id, random() as shuffle_order
    from public.questions q
    where q.exam_set_id = p_exam_set_id
      and (p_topic_group is null or q.topic_group = p_topic_group)
    order by shuffle_order
    limit p_question_count
  ) selected;

  return v_attempt_id;
end;
$function$;

create or replace function public.save_customs_exam_answer(
  p_attempt_id uuid,
  p_question_id uuid,
  p_selected_choice_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user_id uuid := auth.uid();
  v_exam_set_id uuid;
  v_attempt_status text;
  v_feedback_mode text;
  v_existing_choice_id uuid;
  v_feedback jsonb;
begin
  if v_user_id is null then
    raise exception using errcode = '42501', message = 'Authentication required';
  end if;

  select ea.exam_set_id, ea.status, ea.feedback_mode
    into v_exam_set_id, v_attempt_status, v_feedback_mode
  from public.exam_attempts ea
  where ea.id = p_attempt_id
    and ea.user_id = v_user_id
  for update;

  if not found then
    raise exception using errcode = '42501', message = 'Attempt not found';
  end if;

  if v_attempt_status <> 'in_progress' then
    raise exception using errcode = '55000', message = 'Attempt is not in progress';
  end if;

  if not exists (
    select 1
    from public.exam_sets es
    where es.id = v_exam_set_id
      and es.is_published is true
      and (select public.can_access_exam(es.id))
  ) then
    raise exception using errcode = '42501', message = 'Exam access has been revoked';
  end if;

  if p_selected_choice_id is null
    or not exists (
      select 1
      from public.exam_attempt_questions aq
      join public.choices c on c.question_id = aq.question_id
      where aq.attempt_id = p_attempt_id
        and aq.question_id = p_question_id
        and c.id = p_selected_choice_id
    ) then
    raise exception using errcode = '22023', message = 'Invalid answer';
  end if;

  if v_feedback_mode = 'per_question' then
    select ua.selected_choice_id
      into v_existing_choice_id
    from public.user_answers ua
    where ua.attempt_id = p_attempt_id
      and ua.question_id = p_question_id;

    if found and v_existing_choice_id is not null
      and v_existing_choice_id <> p_selected_choice_id then
      raise exception using errcode = '55000', message = 'Answer is locked after feedback';
    end if;
  end if;

  insert into public.user_answers (attempt_id, question_id, selected_choice_id, updated_at)
  values (p_attempt_id, p_question_id, p_selected_choice_id, now())
  on conflict (attempt_id, question_id)
  do update set
    selected_choice_id = excluded.selected_choice_id,
    updated_at = excluded.updated_at;

  if v_feedback_mode = 'after_exam' then
    return jsonb_build_object('feedback_available', false);
  end if;

  if not exists (
    select 1
    from public.choices c
    where c.question_id = p_question_id
      and c.is_correct is true
  ) then
    raise exception using errcode = '55000', message = 'Answer key is missing';
  end if;

  select jsonb_build_object(
    'feedback_available', true,
    'is_correct', selected.is_correct,
    'correct_answer', correct.choice_label,
    'explanation', q.explanation,
    'reference_source', q.reference_source
  )
    into v_feedback
  from public.questions q
  join public.choices selected
    on selected.question_id = q.id
   and selected.id = p_selected_choice_id
  join lateral (
    select c.choice_label
    from public.choices c
    where c.question_id = q.id
      and c.is_correct is true
    order by c.choice_label
    limit 1
  ) correct on true
  where q.id = p_question_id
    and q.exam_set_id = v_exam_set_id;

  return v_feedback;
end;
$function$;

create or replace function public.submit_customs_exam(p_attempt_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user_id uuid := auth.uid();
  v_attempt public.exam_attempts%rowtype;
  v_total integer;
  v_correct integer;
  v_unanswered integer;
  v_incorrect integer;
  v_duration integer;
  v_percentage numeric(5, 2);
  v_breakdown jsonb;
begin
  if v_user_id is null then
    raise exception using errcode = '42501', message = 'Authentication required';
  end if;

  select ea.*
    into v_attempt
  from public.exam_attempts ea
  where ea.id = p_attempt_id
    and ea.user_id = v_user_id
  for update;

  if not found then
    raise exception using errcode = '42501', message = 'Attempt not found';
  end if;

  if not exists (
    select 1
    from public.exam_sets es
    where es.id = v_attempt.exam_set_id
      and es.is_published is true
      and (select public.can_access_exam(es.id))
  ) then
    raise exception using errcode = '42501', message = 'Exam access has been revoked';
  end if;

  if v_attempt.status = 'submitted' then
    return (
      select jsonb_build_object(
        'score', er.score,
        'max_score', er.max_score,
        'correct_count', er.correct_count,
        'incorrect_count', er.incorrect_count,
        'unanswered_count', er.unanswered_count,
        'percentage', er.percentage,
        'subject_breakdown', er.subject_breakdown
      )
      from public.exam_results er
      where er.attempt_id = p_attempt_id
    );
  end if;

  if v_attempt.status <> 'in_progress' then
    raise exception using errcode = '55000', message = 'Attempt cannot be submitted';
  end if;

  v_duration := greatest(
    extract(epoch from (now() - v_attempt.started_at))::integer,
    0
  );

  with category_scores as (
    select
      coalesce(q.category, 'other') as category,
      count(*)::integer as total,
      count(*) filter (where c.is_correct is true)::integer as correct,
      count(*) filter (where ua.selected_choice_id is null)::integer as unanswered
    from public.exam_attempt_questions aq
    join public.questions q on q.id = aq.question_id
    left join public.user_answers ua
      on ua.question_id = q.id
     and ua.attempt_id = p_attempt_id
    left join public.choices c
      on c.id = ua.selected_choice_id
     and c.question_id = q.id
    where aq.attempt_id = p_attempt_id
    group by coalesce(q.category, 'other')
  )
  select
    coalesce(sum(cs.total), 0)::integer,
    coalesce(sum(cs.correct), 0)::integer,
    coalesce(sum(cs.unanswered), 0)::integer,
    coalesce(
      jsonb_object_agg(
        cs.category,
        jsonb_build_object(
          'total', cs.total,
          'correct', cs.correct,
          'incorrect', cs.total - cs.correct - cs.unanswered,
          'unanswered', cs.unanswered
        )
      ),
      '{}'::jsonb
    )
  into v_total, v_correct, v_unanswered, v_breakdown
  from category_scores cs;

  if v_total <> v_attempt.question_count then
    raise exception using errcode = '55000', message = 'Attempt question set is incomplete';
  end if;

  v_incorrect := greatest(v_total - v_correct - v_unanswered, 0);
  v_percentage := case
    when v_total = 0 then 0
    else round(v_correct * 100.0 / v_total, 2)
  end;

  update public.exam_attempts
  set
    status = 'submitted',
    submitted_at = now(),
    duration_seconds = v_duration
  where id = p_attempt_id;

  insert into public.exam_results (
    attempt_id,
    user_id,
    exam_set_id,
    score,
    max_score,
    correct_count,
    incorrect_count,
    unanswered_count,
    percentage,
    duration_seconds,
    subject_breakdown
  )
  values (
    p_attempt_id,
    v_user_id,
    v_attempt.exam_set_id,
    v_correct,
    v_total,
    v_correct,
    v_incorrect,
    v_unanswered,
    v_percentage,
    v_duration,
    v_breakdown
  )
  on conflict (attempt_id) do update set
    score = excluded.score,
    max_score = excluded.max_score,
    correct_count = excluded.correct_count,
    incorrect_count = excluded.incorrect_count,
    unanswered_count = excluded.unanswered_count,
    percentage = excluded.percentage,
    duration_seconds = excluded.duration_seconds,
    subject_breakdown = excluded.subject_breakdown;

  return jsonb_build_object(
    'score', v_correct,
    'max_score', v_total,
    'correct_count', v_correct,
    'incorrect_count', v_incorrect,
    'unanswered_count', v_unanswered,
    'percentage', v_percentage,
    'subject_breakdown', v_breakdown
  );
end;
$function$;

create or replace function public.get_customs_exam_review(p_attempt_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_attempt public.exam_attempts%rowtype;
  v_review jsonb;
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required';
  end if;

  select ea.*
    into v_attempt
  from public.exam_attempts ea
  where ea.id = p_attempt_id
    and ea.user_id = (select auth.uid());

  if not found or v_attempt.status <> 'submitted' then
    raise exception using errcode = '42501', message = 'Submitted attempt not found';
  end if;

  if not exists (
    select 1
    from public.exam_sets es
    where es.id = v_attempt.exam_set_id
      and es.is_published is true
      and (select public.can_access_exam(es.id))
  ) then
    raise exception using errcode = '42501', message = 'Exam access has been revoked';
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'question_id', q.id,
        'question_order', aq.question_order,
        'category', q.category,
        'question_text', q.question_text,
        'selected_answer', selected.choice_label,
        'correct_answer', correct.choice_label,
        'is_correct', coalesce(selected.is_correct, false),
        'explanation', q.explanation,
        'reference_source', q.reference_source,
        'choices', (
          select jsonb_agg(
            jsonb_build_object(
              'label', c.choice_label,
              'text', c.choice_text,
              'is_correct', c.is_correct
            )
            order by c.choice_label
          )
          from public.choices c
          where c.question_id = q.id
        )
      )
      order by aq.question_order
    ),
    '[]'::jsonb
  )
    into v_review
  from public.exam_attempt_questions aq
  join public.questions q on q.id = aq.question_id
  left join public.user_answers ua
    on ua.question_id = q.id
   and ua.attempt_id = p_attempt_id
  left join public.choices selected
    on selected.id = ua.selected_choice_id
   and selected.question_id = q.id
  left join lateral (
    select c.choice_label
    from public.choices c
    where c.question_id = q.id
      and c.is_correct is true
    order by c.choice_label
    limit 1
  ) correct on true
  where aq.attempt_id = p_attempt_id;

  return v_review;
end;
$function$;

revoke all on function public.start_customs_exam(uuid, text, integer, text)
  from public, anon, authenticated;
revoke all on function public.save_customs_exam_answer(uuid, uuid, uuid)
  from public, anon, authenticated;
revoke all on function public.submit_customs_exam(uuid)
  from public, anon, authenticated;
revoke all on function public.get_customs_exam_review(uuid)
  from public, anon, authenticated;

grant execute on function public.start_customs_exam(uuid, text, integer, text)
  to authenticated;
grant execute on function public.save_customs_exam_answer(uuid, uuid, uuid)
  to authenticated;
grant execute on function public.submit_customs_exam(uuid)
  to authenticated;
grant execute on function public.get_customs_exam_review(uuid)
  to authenticated;

commit;
