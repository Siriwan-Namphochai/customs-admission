"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useCallback, useEffect, useMemo, useState } from "react";
import { createClient } from "@/lib/supabase/client";
import {
  CUSTOMS_OFFICER_EXAM_SET_ID,
  CUSTOMS_OFFICER_QUESTION_COUNT,
} from "@/lib/exams/customs-officer";

type FeedbackMode = "per_question" | "after_exam";

type Choice = {
  id: string;
  question_id: string;
  choice_label: string;
  choice_text: string;
};

type Question = {
  id: string;
  question_text: string;
  category: string | null;
  question_order: number;
  choices: Choice[];
};

type Feedback = {
  isCorrect: boolean;
  correctAnswer: string;
  explanation: string;
  referenceSource: string | null;
};

type ScoreResult = {
  score: number;
  maxScore: number;
  correctCount: number;
  incorrectCount: number;
  unansweredCount: number;
  percentage: number;
  subjectBreakdown: Record<
    string,
    { total: number; correct: number; incorrect: number; unanswered: number }
  >;
};

type ReviewChoice = {
  label: string;
  text: string;
  isCorrect: boolean;
};

type ReviewQuestion = {
  question_id: string;
  question_order: number;
  category: string | null;
  question_text: string;
  selected_answer: string | null;
  correct_answer: string | null;
  is_correct: boolean;
  explanation: string | null;
  reference_source: string | null;
  choices: ReviewChoice[];
};

type QuestionRow = Omit<Question, "choices">;

const categoryLabels: Record<string, string> = {
  law: "กฎหมายศุลกากร",
  customs_trade: "กรมศุลกากรและการค้า",
  math: "คณิตศาสตร์",
  english: "ภาษาอังกฤษ",
};

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function readNumber(value: unknown): number | null {
  const parsed = typeof value === "number" ? value : Number(value);
  return Number.isFinite(parsed) ? parsed : null;
}

function parseFeedback(value: unknown): Feedback | null {
  if (!isRecord(value) || value.feedback_available !== true) {
    return null;
  }

  if (
    typeof value.is_correct !== "boolean" ||
    typeof value.correct_answer !== "string" ||
    typeof value.explanation !== "string"
  ) {
    return null;
  }

  return {
    isCorrect: value.is_correct,
    correctAnswer: value.correct_answer,
    explanation: value.explanation,
    referenceSource:
      typeof value.reference_source === "string" ? value.reference_source : null,
  };
}

function parseScoreResult(value: unknown): ScoreResult | null {
  if (!isRecord(value) || !isRecord(value.subject_breakdown)) {
    return null;
  }

  const score = readNumber(value.score);
  const maxScore = readNumber(value.max_score);
  const correctCount = readNumber(value.correct_count);
  const incorrectCount = readNumber(value.incorrect_count);
  const unansweredCount = readNumber(value.unanswered_count);
  const percentage = readNumber(value.percentage);

  if (
    score === null ||
    maxScore === null ||
    correctCount === null ||
    incorrectCount === null ||
    unansweredCount === null ||
    percentage === null
  ) {
    return null;
  }

  const subjectBreakdown: ScoreResult["subjectBreakdown"] = {};
  for (const [category, rawCounts] of Object.entries(value.subject_breakdown)) {
    if (!isRecord(rawCounts)) {
      return null;
    }

    const total = readNumber(rawCounts.total);
    const correct = readNumber(rawCounts.correct);
    const incorrect = readNumber(rawCounts.incorrect);
    const unanswered = readNumber(rawCounts.unanswered);
    if (
      total === null ||
      correct === null ||
      incorrect === null ||
      unanswered === null
    ) {
      return null;
    }

    subjectBreakdown[category] = { total, correct, incorrect, unanswered };
  }

  return {
    score,
    maxScore,
    correctCount,
    incorrectCount,
    unansweredCount,
    percentage,
    subjectBreakdown,
  };
}

function parseReview(value: unknown): ReviewQuestion[] | null {
  if (!Array.isArray(value)) {
    return null;
  }

  const parsed: ReviewQuestion[] = [];
  for (const rawItem of value) {
    if (!isRecord(rawItem) || !Array.isArray(rawItem.choices)) {
      return null;
    }

    const questionOrder = readNumber(rawItem.question_order);
    if (
      typeof rawItem.question_id !== "string" ||
      questionOrder === null ||
      typeof rawItem.question_text !== "string" ||
      typeof rawItem.is_correct !== "boolean"
    ) {
      return null;
    }

    const choices: ReviewChoice[] = [];
    for (const rawChoice of rawItem.choices) {
      if (
        !isRecord(rawChoice) ||
        typeof rawChoice.label !== "string" ||
        typeof rawChoice.text !== "string" ||
        typeof rawChoice.is_correct !== "boolean"
      ) {
        return null;
      }

      choices.push({
        label: rawChoice.label,
        text: rawChoice.text,
        isCorrect: rawChoice.is_correct,
      });
    }

    parsed.push({
      question_id: rawItem.question_id,
      question_order: questionOrder,
      category: typeof rawItem.category === "string" ? rawItem.category : null,
      question_text: rawItem.question_text,
      selected_answer:
        typeof rawItem.selected_answer === "string" ? rawItem.selected_answer : null,
      correct_answer:
        typeof rawItem.correct_answer === "string" ? rawItem.correct_answer : null,
      is_correct: rawItem.is_correct,
      explanation:
        typeof rawItem.explanation === "string" ? rawItem.explanation : null,
      reference_source:
        typeof rawItem.reference_source === "string"
          ? rawItem.reference_source
          : null,
      choices,
    });
  }

  return parsed;
}

function getErrorMessage(error: unknown, fallback: string): string {
  return isRecord(error) && typeof error.message === "string"
    ? error.message
    : error instanceof Error
      ? error.message
      : fallback;
}

export default function PracticeExamRunner() {
  const router = useRouter();
  const supabase = useMemo(() => createClient(), []);
  const [pageLoading, setPageLoading] = useState(true);
  const [examReady, setExamReady] = useState(false);
  const [examTitle, setExamTitle] = useState("ชุดฝึกหัดนักวิชาการศุลกากรปฏิบัติการ ภาค ข");
  const [totalQuestions, setTotalQuestions] = useState(
    CUSTOMS_OFFICER_QUESTION_COUNT
  );
  const [feedbackMode, setFeedbackMode] = useState<FeedbackMode>("after_exam");
  const [questions, setQuestions] = useState<Question[]>([]);
  const [answers, setAnswers] = useState<Record<string, string>>({});
  const [feedback, setFeedback] = useState<Record<string, Feedback>>({});
  const [attemptId, setAttemptId] = useState<string | null>(null);
  const [currentIndex, setCurrentIndex] = useState(0);
  const [scoreResult, setScoreResult] = useState<ScoreResult | null>(null);
  const [review, setReview] = useState<ReviewQuestion[] | null>(null);
  const [errorMessage, setErrorMessage] = useState("");
  const [phase, setPhase] = useState<"setup" | "running" | "result">("setup");
  const [isStarting, setIsStarting] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [savingQuestionId, setSavingQuestionId] = useState<string | null>(null);

  useEffect(() => {
    let active = true;

    async function loadAccess() {
      try {
        const {
          data: { user },
          error: authError,
        } = await supabase.auth.getUser();

        if (authError) {
          throw authError;
        }

        if (!user) {
          router.replace("/login");
          return;
        }

        const { data: profile, error: profileError } = await supabase
          .from("profiles")
          .select("status")
          .eq("id", user.id)
          .maybeSingle();

        if (profileError) {
          throw profileError;
        }

        if (!profile || profile.status !== "approved") {
          if (active) {
            setErrorMessage("ข้อสอบนี้เปิดสำหรับสมาชิกที่ได้รับอนุมัติแล้วเท่านั้น");
          }
          return;
        }

        const { data: examSet, error: examError } = await supabase
          .from("exam_sets")
          .select("title,total_questions,is_published")
          .eq("id", CUSTOMS_OFFICER_EXAM_SET_ID)
          .maybeSingle();

        if (examError) {
          throw examError;
        }

        if (!examSet || examSet.is_published !== true) {
          if (active) {
            setErrorMessage("ยังไม่พบชุดข้อสอบที่เปิดใช้งาน กรุณาติดต่อผู้ดูแลระบบ");
          }
          return;
        }

        if (active) {
          setExamTitle(examSet.title);
          setTotalQuestions(examSet.total_questions);
          setExamReady(true);
        }
      } catch (error) {
        if (active) {
          setErrorMessage(
            `ตรวจสอบสิทธิ์หรือโหลดชุดข้อสอบไม่สำเร็จ: ${getErrorMessage(
              error,
              "กรุณาลองใหม่"
            )}`
          );
        }
      } finally {
        if (active) {
          setPageLoading(false);
        }
      }
    }

    void loadAccess();
    return () => {
      active = false;
    };
  }, [router, supabase]);

  const requestFeedback = useCallback(
    async (currentAttemptId: string, questionId: string, choiceId: string) => {
      const { data, error } = await supabase.rpc("save_customs_exam_answer", {
        p_attempt_id: currentAttemptId,
        p_question_id: questionId,
        p_selected_choice_id: choiceId,
      });

      if (error) {
        throw error;
      }

      const parsed = parseFeedback(data);
      if (!parsed) {
        throw new Error("ระบบไม่ได้ส่งข้อมูลเฉลยที่ถูกต้องกลับมา");
      }

      setFeedback((previous) => ({ ...previous, [questionId]: parsed }));
    },
    [supabase]
  );

  async function startExam() {
    setErrorMessage("");
    setIsStarting(true);
    setFeedback({});
    setReview(null);
    setScoreResult(null);

    try {
      const { data: rawAttemptId, error: attemptError } = await supabase.rpc(
        "start_customs_exam",
        {
          p_exam_set_id: CUSTOMS_OFFICER_EXAM_SET_ID,
          p_feedback_mode: feedbackMode,
        }
      );

      if (attemptError) {
        throw attemptError;
      }
      if (typeof rawAttemptId !== "string") {
        throw new Error("เริ่มทำข้อสอบไม่สำเร็จ: ไม่ได้รับรหัสการสอบ");
      }

      const { data: questionRows, error: questionError } = await supabase
        .from("questions")
        .select("id,question_text,category,question_order")
        .eq("exam_set_id", CUSTOMS_OFFICER_EXAM_SET_ID)
        .order("question_order", { ascending: true });

      if (questionError) {
        throw questionError;
      }
      const rows: QuestionRow[] = questionRows ?? [];
      if (rows.length !== totalQuestions) {
        throw new Error(
          `คลังข้อสอบมี ${rows.length} ข้อ แต่กำหนดไว้ ${totalQuestions} ข้อ`
        );
      }

      const questionIds = rows.map((question) => question.id);
      const { data: choiceRows, error: choiceError } = await supabase
        .from("choices")
        .select("id,question_id,choice_label,choice_text")
        .in("question_id", questionIds)
        .order("choice_label", { ascending: true });

      if (choiceError) {
        throw choiceError;
      }

      const choicesByQuestion = new Map<string, Choice[]>();
      for (const choice of choiceRows ?? []) {
        const group = choicesByQuestion.get(choice.question_id) ?? [];
        group.push(choice);
        choicesByQuestion.set(choice.question_id, group);
      }

      const loadedQuestions = rows.map((question) => ({
        ...question,
        choices: choicesByQuestion.get(question.id) ?? [],
      }));

      if (loadedQuestions.some((question) => question.choices.length !== 4)) {
        throw new Error("มีข้อสอบที่ตัวเลือกไม่ครบ 4 ข้อ กรุณาติดต่อผู้ดูแลระบบ");
      }

      const { data: answerRows, error: answerError } = await supabase
        .from("user_answers")
        .select("question_id,selected_choice_id")
        .eq("attempt_id", rawAttemptId);

      if (answerError) {
        throw answerError;
      }

      const restoredAnswers: Record<string, string> = {};
      for (const answer of answerRows ?? []) {
        if (answer.selected_choice_id) {
          restoredAnswers[answer.question_id] = answer.selected_choice_id;
        }
      }

      setAttemptId(rawAttemptId);
      setQuestions(loadedQuestions);
      setAnswers(restoredAnswers);
      setCurrentIndex(0);
      setPhase("running");

      const firstQuestion = loadedQuestions[0];
      const firstChoiceId = restoredAnswers[firstQuestion.id];
      if (feedbackMode === "per_question" && firstChoiceId) {
        try {
          await requestFeedback(rawAttemptId, firstQuestion.id, firstChoiceId);
        } catch (error) {
          setErrorMessage(
            `โหลดเฉลยข้อที่บันทึกไว้ไม่สำเร็จ: ${getErrorMessage(
              error,
              "กรุณาลองเลือกคำตอบเดิมอีกครั้ง"
            )}`
          );
        }
      }
    } catch (error) {
      setErrorMessage(
        `เริ่มข้อสอบไม่สำเร็จ: ${getErrorMessage(error, "กรุณาลองใหม่")}`
      );
    } finally {
      setIsStarting(false);
    }
  }

  async function saveAnswer(question: Question, choiceId: string) {
    if (!attemptId || savingQuestionId) {
      return;
    }

    if (
      feedbackMode === "per_question" &&
      feedback[question.id] &&
      answers[question.id] !== choiceId
    ) {
      return;
    }

    setSavingQuestionId(question.id);
    setErrorMessage("");

    try {
      const { data, error } = await supabase.rpc("save_customs_exam_answer", {
        p_attempt_id: attemptId,
        p_question_id: question.id,
        p_selected_choice_id: choiceId,
      });

      if (error) {
        throw error;
      }

      setAnswers((previous) => ({ ...previous, [question.id]: choiceId }));
      if (feedbackMode === "per_question") {
        const parsed = parseFeedback(data);
        if (!parsed) {
          throw new Error("ระบบไม่ได้ส่งข้อมูลเฉลยที่ถูกต้องกลับมา");
        }
        setFeedback((previous) => ({ ...previous, [question.id]: parsed }));
      }
    } catch (error) {
      setErrorMessage(
        `บันทึกคำตอบไม่สำเร็จ: ${getErrorMessage(error, "กรุณาลองอีกครั้ง")}`
      );
    } finally {
      setSavingQuestionId(null);
    }
  }

  function navigateTo(index: number) {
    const nextIndex = Math.max(0, Math.min(index, questions.length - 1));
    const nextQuestion = questions[nextIndex];
    setCurrentIndex(nextIndex);

    const savedChoiceId = answers[nextQuestion.id];
    if (
      feedbackMode === "per_question" &&
      savedChoiceId &&
      !feedback[nextQuestion.id] &&
      attemptId
    ) {
      setSavingQuestionId(nextQuestion.id);
      setErrorMessage("");
      void requestFeedback(attemptId, nextQuestion.id, savedChoiceId)
        .catch((error: unknown) => {
          setErrorMessage(
            `โหลดเฉลยไม่สำเร็จ: ${getErrorMessage(error, "กรุณาลองใหม่")}`
          );
        })
        .finally(() => setSavingQuestionId(null));
    }
  }

  async function submitExam() {
    if (!attemptId || isSubmitting) {
      return;
    }

    const unanswered = questions.length - Object.keys(answers).length;
    if (
      unanswered > 0 &&
      !window.confirm(`ยังไม่ได้ตอบ ${unanswered} ข้อ ต้องการส่งข้อสอบหรือไม่?`)
    ) {
      return;
    }
    if (
      unanswered === 0 &&
      !window.confirm("ยืนยันส่งข้อสอบและดูผลพร้อมเฉลยทั้งหมดหรือไม่?")
    ) {
      return;
    }

    setErrorMessage("");
    setIsSubmitting(true);

    try {
      const { data: resultData, error: resultError } = await supabase.rpc(
        "submit_customs_exam",
        { p_attempt_id: attemptId }
      );
      if (resultError) {
        throw resultError;
      }

      const parsedResult = parseScoreResult(resultData);
      if (!parsedResult) {
        throw new Error("ระบบส่งผลคะแนนกลับมาในรูปแบบที่ไม่ถูกต้อง");
      }
      setScoreResult(parsedResult);
      setPhase("result");

      const { data: reviewData, error: reviewError } = await supabase.rpc(
        "get_customs_exam_review",
        { p_attempt_id: attemptId }
      );
      if (reviewError) {
        throw reviewError;
      }

      const parsedReview = parseReview(reviewData);
      if (!parsedReview || parsedReview.length !== questions.length) {
        throw new Error("โหลดเฉลยหลังส่งข้อสอบไม่ครบ");
      }
      setReview(parsedReview);
    } catch (error) {
      setErrorMessage(
        `ส่งข้อสอบหรือโหลดผลไม่สำเร็จ: ${getErrorMessage(
          error,
          "กรุณาลองใหม่"
        )}`
      );
    } finally {
      setIsSubmitting(false);
    }
  }

  async function loadReview() {
    if (!attemptId) {
      return;
    }

    setErrorMessage("");
    setIsSubmitting(true);
    try {
      const { data, error } = await supabase.rpc("get_customs_exam_review", {
        p_attempt_id: attemptId,
      });
      if (error) {
        throw error;
      }
      const parsed = parseReview(data);
      if (!parsed || parsed.length !== questions.length) {
        throw new Error("โหลดเฉลยหลังส่งข้อสอบไม่ครบ");
      }
      setReview(parsed);
    } catch (error) {
      setErrorMessage(
        `โหลดเฉลยไม่สำเร็จ: ${getErrorMessage(error, "กรุณาลองอีกครั้ง")}`
      );
    } finally {
      setIsSubmitting(false);
    }
  }

  const currentQuestion = questions[currentIndex];
  const answeredCount = Object.keys(answers).length;

  return (
    <main className="min-h-screen bg-slate-950 px-4 py-8 text-white sm:px-6 lg:px-8">
      <div className="mx-auto max-w-4xl">
        <nav className="mb-8 flex items-center justify-between gap-4">
          <Link
            href="/exams/customs-officer"
            className="text-sm text-slate-300 hover:text-amber-400"
          >
            ← กลับภาพรวมข้อสอบ
          </Link>
          <span className="text-sm font-semibold tracking-wider text-amber-400">
            CUSTOMS ADMISSION
          </span>
        </nav>

        <header className="rounded-3xl border border-slate-800 bg-[#111D32] p-6 sm:p-8">
          <p className="text-sm font-semibold uppercase tracking-[0.18em] text-amber-400">
            แบบฝึกหัดต้นฉบับ · ภาค ข
          </p>
          <h1 className="mt-3 text-2xl font-bold sm:text-3xl">{examTitle}</h1>
          <p className="mt-3 text-sm leading-6 text-slate-300">
            {totalQuestions} ข้อ · ทำซ้ำได้ไม่จำกัด · เปิดสำหรับสมาชิกที่ได้รับอนุมัติแล้ว
          </p>
          <p className="mt-4 rounded-xl border border-amber-700/50 bg-amber-950/30 p-4 text-sm leading-6 text-amber-100">
            ชุดนี้เป็นข้อสอบฝึกหัดที่แต่งขึ้นใหม่ ไม่ใช่ข้อสอบจริงหรือสัดส่วนทางการ
            แหล่งกฎหมายและข้อเท็จจริงบางข้อยังรอตรวจทาน
          </p>
        </header>

        {pageLoading ? (
          <p className="mt-8 text-slate-300">กำลังตรวจสอบสิทธิ์และโหลดชุดข้อสอบ...</p>
        ) : !examReady ? (
          <div className="mt-8 rounded-2xl border border-red-900 bg-red-950/40 p-5 text-red-200">
            {errorMessage || "ไม่สามารถเปิดชุดข้อสอบได้"}
          </div>
        ) : phase === "setup" ? (
          <section className="mt-8 rounded-2xl border border-slate-800 bg-[#111D32] p-6 sm:p-8">
            <h2 className="text-xl font-bold">เลือกรูปแบบเฉลย</h2>
            <div className="mt-5 grid gap-4">
              <label className="flex cursor-pointer gap-3 rounded-xl border border-slate-700 p-4 hover:border-amber-400">
                <input
                  type="radio"
                  name="feedbackMode"
                  value="per_question"
                  checked={feedbackMode === "per_question"}
                  onChange={() => setFeedbackMode("per_question")}
                  className="mt-1 accent-amber-400"
                />
                <span>
                  <span className="block font-semibold">เฉลยหลังตอบแต่ละข้อ</span>
                  <span className="mt-1 block text-sm text-slate-400">
                    เมื่อเลือกคำตอบ ระบบจะแสดงว่าถูกหรือผิด พร้อมคำอธิบายทันที
                  </span>
                </span>
              </label>
              <label className="flex cursor-pointer gap-3 rounded-xl border border-slate-700 p-4 hover:border-amber-400">
                <input
                  type="radio"
                  name="feedbackMode"
                  value="after_exam"
                  checked={feedbackMode === "after_exam"}
                  onChange={() => setFeedbackMode("after_exam")}
                  className="mt-1 accent-amber-400"
                />
                <span>
                  <span className="block font-semibold">เฉลยหลังส่งข้อสอบทั้งหมด</span>
                  <span className="mt-1 block text-sm text-slate-400">
                    ระหว่างทำจะไม่แสดงเฉลย เมื่อส่งแล้วจะแสดงคะแนนและเฉลยครบทุกข้อ
                  </span>
                </span>
              </label>
            </div>

            {errorMessage && (
              <p className="mt-5 rounded-xl border border-red-800 bg-red-900/30 p-4 text-sm text-red-200">
                {errorMessage}
              </p>
            )}

            <button
              type="button"
              onClick={startExam}
              disabled={isStarting}
              className="mt-6 rounded-xl bg-amber-400 px-6 py-3 font-semibold text-slate-950 hover:bg-amber-300 disabled:opacity-50"
            >
              {isStarting ? "กำลังเตรียมข้อสอบ..." : "เริ่มทำข้อสอบ"}
            </button>
          </section>
        ) : null}

        {phase === "running" && currentQuestion && (
          <section className="mt-8 rounded-2xl border border-slate-800 bg-[#111D32] p-6 sm:p-8">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <p className="font-semibold text-amber-300">
                ข้อ {currentQuestion.question_order} / {questions.length}
              </p>
              <p className="text-sm text-slate-400">
                ตอบแล้ว {answeredCount} / {questions.length}
              </p>
            </div>
            <div className="mt-3 h-2 overflow-hidden rounded-full bg-slate-800">
              <div
                className="h-full rounded-full bg-amber-400 transition-all"
                style={{
                  width: `${(answeredCount / questions.length) * 100}%`,
                }}
              />
            </div>

            <p className="mt-5 text-sm text-slate-400">
              {categoryLabels[currentQuestion.category || ""] ||
                "ความรู้ทั่วไป"}
            </p>
            <h2 className="mt-2 text-lg font-semibold leading-8">
              {currentQuestion.question_text}
            </h2>

            <div className="mt-6 grid gap-3">
              {currentQuestion.choices.map((choice) => {
                const isSelected = answers[currentQuestion.id] === choice.id;
                const currentFeedback = feedback[currentQuestion.id];
                const isCorrectAnswer =
                  currentFeedback?.correctAnswer === choice.choice_label;

                return (
                  <button
                    key={choice.id}
                    type="button"
                    onClick={() => void saveAnswer(currentQuestion, choice.id)}
                    disabled={
                      savingQuestionId !== null ||
                      (feedbackMode === "per_question" &&
                        currentFeedback !== undefined)
                    }
                    className={`flex w-full items-start gap-3 rounded-xl border p-4 text-left leading-6 transition ${
                      isCorrectAnswer
                        ? "border-emerald-500 bg-emerald-950/40"
                        : isSelected && currentFeedback && !currentFeedback.isCorrect
                          ? "border-red-500 bg-red-950/40"
                          : isSelected
                            ? "border-amber-400 bg-amber-950/30"
                            : "border-slate-700 hover:border-slate-500"
                    } disabled:cursor-not-allowed`}
                  >
                    <span className="font-bold text-amber-300">
                      {choice.choice_label}.
                    </span>
                    <span>{choice.choice_text}</span>
                    {isSelected && savingQuestionId === currentQuestion.id && (
                      <span className="ml-auto text-xs text-slate-400">
                        กำลังบันทึก...
                      </span>
                    )}
                  </button>
                );
              })}
            </div>

            {feedback[currentQuestion.id] && (
              <div
                className={`mt-6 rounded-xl border p-5 ${
                  feedback[currentQuestion.id].isCorrect
                    ? "border-emerald-700 bg-emerald-950/30 text-emerald-100"
                    : "border-amber-700 bg-amber-950/30 text-amber-100"
                }`}
              >
                <p className="font-bold">
                  {feedback[currentQuestion.id].isCorrect
                    ? "ตอบถูก"
                    : `ตอบผิด — คำตอบที่ถูกคือ ${feedback[currentQuestion.id].correctAnswer}`}
                </p>
                <p className="mt-2 text-sm leading-6">
                  {feedback[currentQuestion.id].explanation}
                </p>
                {feedback[currentQuestion.id].referenceSource && (
                  <p className="mt-3 break-words text-xs opacity-80">
                    แหล่งประกอบ: {feedback[currentQuestion.id].referenceSource}
                  </p>
                )}
              </div>
            )}

            {feedbackMode === "after_exam" && answers[currentQuestion.id] && (
              <p className="mt-5 text-sm text-slate-400">
                บันทึกคำตอบแล้ว เฉลยจะแสดงหลังส่งข้อสอบ
              </p>
            )}

            {errorMessage && (
              <p className="mt-5 rounded-xl border border-red-800 bg-red-900/30 p-4 text-sm text-red-200">
                {errorMessage}
              </p>
            )}

            <div className="mt-8 flex flex-wrap items-center justify-between gap-3">
              <button
                type="button"
                onClick={() => navigateTo(currentIndex - 1)}
                disabled={currentIndex === 0 || savingQuestionId !== null}
                className="rounded-xl border border-slate-600 px-4 py-3 text-sm hover:border-amber-400 disabled:opacity-40"
              >
                ข้อก่อนหน้า
              </button>
              {currentIndex < questions.length - 1 ? (
                <button
                  type="button"
                  onClick={() => navigateTo(currentIndex + 1)}
                  disabled={savingQuestionId !== null}
                  className="rounded-xl bg-slate-700 px-4 py-3 text-sm font-semibold hover:bg-slate-600 disabled:opacity-40"
                >
                  ข้อถัดไป
                </button>
              ) : (
                <button
                  type="button"
                  onClick={() => void submitExam()}
                  disabled={isSubmitting || savingQuestionId !== null}
                  className="rounded-xl bg-amber-400 px-5 py-3 font-semibold text-slate-950 hover:bg-amber-300 disabled:opacity-50"
                >
                  {isSubmitting ? "กำลังส่งข้อสอบ..." : "ส่งข้อสอบและดูผล"}
                </button>
              )}
            </div>
            {currentIndex < questions.length - 1 && (
              <button
                type="button"
                onClick={() => void submitExam()}
                disabled={isSubmitting || savingQuestionId !== null}
                className="mt-5 text-sm text-slate-400 underline hover:text-amber-300 disabled:opacity-40"
              >
                ส่งข้อสอบก่อนถึงข้อสุดท้าย
              </button>
            )}
          </section>
        )}

        {phase === "result" && scoreResult && (
          <section className="mt-8">
            <div className="rounded-2xl border border-slate-800 bg-[#111D32] p-6 sm:p-8">
              <h2 className="text-2xl font-bold">ผลการทำข้อสอบ</h2>
              <p className="mt-3 text-4xl font-bold text-amber-400">
                {scoreResult.score} / {scoreResult.maxScore}
              </p>
              <p className="mt-1 text-slate-300">
                {scoreResult.percentage.toFixed(2)}%
              </p>
              <div className="mt-6 grid gap-3 sm:grid-cols-3">
                <ScoreCard label="ตอบถูก" value={scoreResult.correctCount} />
                <ScoreCard label="ตอบผิด" value={scoreResult.incorrectCount} />
                <ScoreCard label="ไม่ตอบ" value={scoreResult.unansweredCount} />
              </div>
              <div className="mt-6 grid gap-3 sm:grid-cols-2">
                {Object.entries(scoreResult.subjectBreakdown).map(
                  ([category, breakdown]) => (
                    <div
                      key={category}
                      className="rounded-xl border border-slate-700 p-4"
                    >
                      <p className="font-semibold">
                        {categoryLabels[category] || category}
                      </p>
                      <p className="mt-1 text-sm text-slate-400">
                        ถูก {breakdown.correct} / {breakdown.total} · ผิด{" "}
                        {breakdown.incorrect} · ไม่ตอบ {breakdown.unanswered}
                      </p>
                    </div>
                  )
                )}
              </div>
            </div>

            {errorMessage && (
              <p className="mt-5 rounded-xl border border-red-800 bg-red-900/30 p-4 text-sm text-red-200">
                {errorMessage}
              </p>
            )}

            {review ? (
              <div className="mt-8">
                <h3 className="text-xl font-bold">เฉลยและคำอธิบาย</h3>
                <div className="mt-4 grid gap-3">
                  {review.map((item) => (
                    <details
                      key={item.question_id}
                      className="rounded-xl border border-slate-800 bg-[#111D32] p-5"
                    >
                      <summary className="cursor-pointer font-semibold">
                        ข้อ {item.question_order} ·{" "}
                        {item.is_correct ? "ตอบถูก" : "ตอบผิดหรือไม่ตอบ"}
                      </summary>
                      <p className="mt-4 leading-7">{item.question_text}</p>
                      <ul className="mt-3 grid gap-2">
                        {item.choices.map((choice) => (
                          <li
                            key={`${item.question_id}-${choice.label}`}
                            className={`rounded-lg p-3 text-sm ${
                              choice.isCorrect
                                ? "bg-emerald-950/50 text-emerald-100"
                                : choice.label === item.selected_answer
                                  ? "bg-red-950/50 text-red-100"
                                  : "bg-slate-900/60 text-slate-300"
                            }`}
                          >
                            {choice.label}. {choice.text}
                          </li>
                        ))}
                      </ul>
                      <p className="mt-4 text-sm leading-6 text-slate-300">
                        {item.explanation || "ไม่มีคำอธิบาย"}
                      </p>
                      {item.reference_source && (
                        <p className="mt-3 break-words text-xs text-slate-500">
                          แหล่งประกอบ: {item.reference_source}
                        </p>
                      )}
                    </details>
                  ))}
                </div>
              </div>
            ) : (
              <button
                type="button"
                onClick={() => void loadReview()}
                disabled={isSubmitting}
                className="mt-6 rounded-xl border border-amber-500 px-5 py-3 text-amber-200 hover:bg-amber-950/40 disabled:opacity-50"
              >
                โหลดเฉลยอีกครั้ง
              </button>
            )}

            <div className="mt-8 flex flex-wrap gap-3">
              <button
                type="button"
                onClick={() => {
                  setPhase("setup");
                  setQuestions([]);
                  setAnswers({});
                  setFeedback({});
                  setAttemptId(null);
                  setScoreResult(null);
                  setReview(null);
                  setErrorMessage("");
                }}
                className="rounded-xl bg-amber-400 px-5 py-3 font-semibold text-slate-950 hover:bg-amber-300"
              >
                ทำชุดฝึกหัดอีกครั้ง
              </button>
              <Link
                href="/exams/customs-officer"
                className="rounded-xl border border-slate-600 px-5 py-3 hover:border-amber-400"
              >
                กลับภาพรวมข้อสอบ
              </Link>
            </div>
          </section>
        )}
      </div>
    </main>
  );

}

function ScoreCard({ label, value }: { label: string; value: number }) {
  return (
    <div className="rounded-xl border border-slate-700 p-4">
      <p className="text-sm text-slate-400">{label}</p>
      <p className="mt-1 text-2xl font-bold">{value}</p>
    </div>
  );
}
