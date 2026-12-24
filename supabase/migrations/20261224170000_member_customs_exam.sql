begin;

alter table public.exam_sets
  add column if not exists open_to_approved_members boolean not null default false;

alter table public.exam_attempts
  add column if not exists feedback_mode text not null default 'after_exam',
  drop constraint if exists exam_attempts_feedback_mode_check,
  add constraint exam_attempts_feedback_mode_check
    check (feedback_mode in ('per_question', 'after_exam'));

revoke select on table public.questions, public.choices
  from public, anon, authenticated;
revoke select (explanation, reference_source) on table public.questions
  from public, anon, authenticated;
revoke select (is_correct) on table public.choices
  from public, anon, authenticated;

grant select (id, exam_set_id, question_text, difficulty, question_order, category)
  on table public.questions to authenticated;
grant select (id, question_id, choice_label, choice_text)
  on table public.choices to authenticated;

create or replace function public.can_access_exam(p_exam_set_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select
    (select public.is_super_admin())
    or (
      exists (
        select 1
        from public.profiles p
        where p.id = (select auth.uid())
          and p.status = 'approved'
          and (p.starts_at is null or p.starts_at <= now())
          and (p.expires_at is null or p.expires_at > now())
      )
      and (
        exists (
          select 1
          from public.exam_sets es
          where es.id = p_exam_set_id
            and es.open_to_approved_members is true
        )
        or exists (
          select 1
          from public.user_exam_permissions up
          where up.user_id = (select auth.uid())
            and up.exam_set_id = p_exam_set_id
            and (up.starts_at is null or up.starts_at <= now())
            and (up.expires_at is null or up.expires_at > now())
        )
        or exists (
          select 1
          from public.permission_group_members gm
          join public.permission_group_exam_permissions gp
            on gp.group_id = gm.group_id
          where gm.user_id = (select auth.uid())
            and gp.exam_set_id = p_exam_set_id
            and (gp.starts_at is null or gp.starts_at <= now())
            and (gp.expires_at is null or gp.expires_at > now())
        )
      )
    );
$function$;

revoke all on function public.can_access_exam(uuid) from public, anon;
grant execute on function public.can_access_exam(uuid) to authenticated;

create or replace function public.start_customs_exam(
  p_exam_set_id uuid,
  p_feedback_mode text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user_id uuid := auth.uid();
  v_attempt_id uuid;
begin
  if v_user_id is null then
    raise exception using errcode = '42501', message = 'Authentication required';
  end if;

  if p_feedback_mode is null
    or p_feedback_mode not in ('per_question', 'after_exam') then
    raise exception using errcode = '22023', message = 'Invalid feedback mode';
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

  select ea.id
    into v_attempt_id
  from public.exam_attempts ea
  where ea.user_id = v_user_id
    and ea.exam_set_id = p_exam_set_id
    and ea.status = 'in_progress'
    and ea.feedback_mode = p_feedback_mode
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

  insert into public.exam_attempts (user_id, exam_set_id, feedback_mode)
  values (v_user_id, p_exam_set_id, p_feedback_mode)
  returning id into v_attempt_id;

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
      from public.questions q
      join public.choices c on c.question_id = q.id
      where q.id = p_question_id
        and q.exam_set_id = v_exam_set_id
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
    from public.questions q
    left join public.user_answers ua
      on ua.question_id = q.id
     and ua.attempt_id = p_attempt_id
    left join public.choices c
      on c.id = ua.selected_choice_id
     and c.question_id = q.id
    where q.exam_set_id = v_attempt.exam_set_id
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
        'question_order', q.question_order,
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
      order by q.question_order
    ),
    '[]'::jsonb
  )
    into v_review
  from public.questions q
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
  where q.exam_set_id = v_attempt.exam_set_id;

  return v_review;
end;
$function$;

revoke all on function public.start_customs_exam(uuid, text) from public, anon, authenticated;
revoke all on function public.save_customs_exam_answer(uuid, uuid, uuid) from public, anon, authenticated;
revoke all on function public.submit_customs_exam(uuid) from public, anon, authenticated;
revoke all on function public.get_customs_exam_review(uuid) from public, anon, authenticated;

grant execute on function public.start_customs_exam(uuid, text) to authenticated;
grant execute on function public.save_customs_exam_answer(uuid, uuid, uuid) to authenticated;
grant execute on function public.submit_customs_exam(uuid) to authenticated;
grant execute on function public.get_customs_exam_review(uuid) to authenticated;

commit;
