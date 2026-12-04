'use client';

import React, { useMemo, useState } from 'react';
import {
  BookOpen,
  Check,
  CheckCircle2,
  Clock,
  HelpCircle,
  Lock,
  Plus,
  Search,
} from 'lucide-react';
import {
  BossCombatModifiers,
  MAX_DAILY_QUESTIONS,
  MAX_DAILY_STUDY_MINUTES,
  MAX_STUDY_MINUTES_PER_ENTRY,
  MAX_STUDY_QUESTIONS_PER_ENTRY,
  PlayerStats,
  previewStudyReward,
} from '@/lib/game/formulas';
import { getDayKey } from '@/lib/game/quests';
import { formatFullDateTime, formatShortDateTime } from '@/lib/game/datetime';
import type { Attributes } from '@/lib/game/items';
import type { DeckBonusSummary } from '@/lib/game/universes';

export interface StudyEntry {
  id: string;
  subject: string;
  minutes: number;
  didQuestions: boolean;
  questionsDone: number;
  createdAt: string;
  loggedAt?: string;
  rewardApplied?: boolean;
}

export function getStudyDisplayTitle(
  entry: Pick<StudyEntry, 'subject' | 'didQuestions' | 'minutes' | 'questionsDone'>
): string {
  const trimmed = entry.subject?.trim();
  if (trimmed) return trimmed;
  if (entry.didQuestions && entry.questionsDone > 0 && entry.minutes <= 0) {
    return 'Bateria de Questões';
  }
  return 'Estudo Teórico';
}

interface StudyLogCardProps {
  entries: StudyEntry[];
  stats: PlayerStats;
  totalAttributes: Attributes;
  bossAttack: number;
  bossMods?: BossCombatModifiers;
  catchUpMult?: number;
  deckBonuses?: DeckBonusSummary;
  nowTs?: number | null;
  disabled?: boolean;
  onAddStudy: (entry: Omit<StudyEntry, 'id' | 'createdAt'>) => Promise<boolean> | boolean | void;
}

type StudyTab = 'theory' | 'questions';

const TIME_PRESETS = [15, 30, 45, 60, 90, 120];
const QUESTION_PRESETS = [10, 20, 30, 50, 100];

export function StudyLogCard({
  entries,
  stats,
  totalAttributes,
  bossAttack,
  bossMods,
  catchUpMult = 1.0,
  deckBonuses,
  nowTs,
  disabled = false,
  onAddStudy,
}: StudyLogCardProps) {
  const [activeTab, setActiveTab] = useState<StudyTab>('theory');
  const [subject, setSubject] = useState('');
  const [minutesInput, setMinutesInput] = useState<string>('30');
  const [questionsInput, setQuestionsInput] = useState<string>('20');
  const [searchQuery, setSearchQuery] = useState('');

  const parsedMinutes = activeTab === 'theory' ? Math.max(0, parseInt(minutesInput, 10) || 0) : 0;
  const parsedQuestions =
    activeTab === 'questions' ? Math.max(0, parseInt(questionsInput, 10) || 0) : 0;

  const didQuestions = activeTab === 'questions' && parsedQuestions > 0;

  const todayStats = useMemo(() => {
    if (nowTs == null) return { minutes: 0, questions: 0 };
    const todayKey = getDayKey(new Date(nowTs));
    let minutes = 0;
    let questions = 0;
    for (const e of entries) {
      if (!e.loggedAt) continue;
      const dt = new Date(e.loggedAt);
      if (Number.isNaN(dt.getTime()) || getDayKey(dt) !== todayKey) continue;
      minutes += Math.max(0, e.minutes || 0);
      if (e.didQuestions) questions += Math.max(0, e.questionsDone || 0);
    }
    return { minutes, questions };
  }, [entries, nowTs]);

  const remainingMinutesToday = Math.max(0, MAX_DAILY_STUDY_MINUTES - todayStats.minutes);
  const remainingQuestionsToday = Math.max(0, MAX_DAILY_QUESTIONS - todayStats.questions);

  let validationError: string | null = null;
  if (activeTab === 'theory') {
    if (parsedMinutes > 0 && parsedMinutes < 5) {
      validationError = 'Mínimo de 5 minutos por lançamento.';
    } else if (parsedMinutes > MAX_STUDY_MINUTES_PER_ENTRY) {
      validationError = `Máximo de ${MAX_STUDY_MINUTES_PER_ENTRY} min (8h) por lançamento.`;
    } else if (parsedMinutes > 0 && parsedMinutes > remainingMinutesToday) {
      validationError = `Limite diário (${MAX_DAILY_STUDY_MINUTES} min): restam ${remainingMinutesToday} min hoje.`;
    }
  } else {
    if (parsedQuestions > 0 && parsedQuestions < 5) {
      validationError = 'Mínimo de 5 questões por lançamento.';
    } else if (parsedQuestions > MAX_STUDY_QUESTIONS_PER_ENTRY) {
      validationError = `Máximo de ${MAX_STUDY_QUESTIONS_PER_ENTRY} questões por lançamento.`;
    } else if (parsedQuestions > 0 && parsedQuestions > remainingQuestionsToday) {
      validationError = `Limite diário (${MAX_DAILY_QUESTIONS} questões): restam ${remainingQuestionsToday} hoje.`;
    }
  }

  const canSubmit =
    !disabled &&
    !validationError &&
    (activeTab === 'theory' ? parsedMinutes > 0 : parsedQuestions > 0);

  const preview = previewStudyReward(
    stats,
    parsedMinutes,
    didQuestions,
    parsedQuestions,
    totalAttributes,
    bossAttack,
    bossMods,
    catchUpMult,
    deckBonuses
  );
  const catchUpBonusPct = Math.round((Math.max(1, catchUpMult) - 1) * 100);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!canSubmit) return;

    const ok = await onAddStudy({
      subject: subject.trim().slice(0, 120),
      minutes: parsedMinutes,
      didQuestions,
      questionsDone: parsedQuestions,
    });
    if (ok !== false) {
      setSubject('');
    }
  };

  const filteredEntries = entries.filter((e) =>
    getStudyDisplayTitle(e).toLowerCase().includes(searchQuery.trim().toLowerCase())
  );

  const totalMinutes = entries.reduce((acc, cur) => acc + cur.minutes, 0);
  const totalQuestions = entries.reduce((acc, cur) => acc + (cur.questionsDone || 0), 0);

  return (
    <section className="flex flex-col bg-[#23202a] border border-[#342e40] rounded-md overflow-hidden shadow-lg">
      {/* Cabeçalho da Coluna */}
      <div className="bg-[#2c2836] border-b border-[#3a3447] px-4 py-3 flex flex-wrap items-center justify-between gap-2">
        <div className="flex items-center gap-2">
          <BookOpen className="w-4 h-4 text-[#ffbe5d]" />
          <h2 className="font-condensed font-bold text-base tracking-wide text-white uppercase">
            Estudos
          </h2>
          <span className="px-2 py-0.5 rounded-full bg-[#36205d] border border-[#6133b4] text-[11px] font-condensed font-bold text-[#d6c7ff]">
            {entries.length}
          </span>
        </div>

        <div className="flex items-center gap-2 text-[11px] font-condensed text-[#a8a1b5]">
          <span className="bg-[#1a181d] border border-[#3a3447] px-2 py-0.5 rounded text-[#ffbe5d] font-bold">
            {totalMinutes} min
          </span>
          <span className="bg-[#1a181d] border border-[#3a3447] px-2 py-0.5 rounded text-[#24cc8f] font-bold">
            {totalQuestions} questões
          </span>
        </div>
      </div>

      {/* Sub-abas Dedicadas: Teoria | Questões */}
      <div className="bg-[#1f1c26] border-b border-[#342e40] px-3.5 pt-2.5 flex items-center justify-between gap-2">
        <div className="flex items-center gap-1.5">
          {[
            { id: 'theory' as StudyTab, label: 'Teoria', icon: <BookOpen className="w-3.5 h-3.5" /> },
            { id: 'questions' as StudyTab, label: 'Questões', icon: <HelpCircle className="w-3.5 h-3.5" /> },
          ].map((t) => (
            <button
              key={t.id}
              type="button"
              onClick={() => setActiveTab(t.id)}
              className={`flex items-center gap-1.5 px-3 py-2 rounded-t text-xs font-condensed font-bold uppercase tracking-wide border-b-2 transition cursor-pointer ${
                activeTab === t.id
                  ? 'bg-[#2c2836] text-[#ffbe5d] border-[#ffbe5d]'
                  : 'text-[#a8a1b5] border-transparent hover:text-white hover:bg-[#23202a]'
              }`}
            >
              {t.icon}
              {t.label}
            </button>
          ))}
        </div>
        <span className="text-[10px] font-condensed text-[#8a8299] pb-1.5">
          {activeTab === 'theory'
            ? `Hoje: ${todayStats.minutes}/${MAX_DAILY_STUDY_MINUTES} min`
            : `Hoje: ${todayStats.questions}/${MAX_DAILY_QUESTIONS} q`}
        </span>
      </div>

      <div className="p-3.5 space-y-3">
        {/* Formulário Específico da Aba Selecionada */}
        <form
          onSubmit={handleSubmit}
          className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3.5 space-y-3 text-sm shadow-inner"
        >
          {activeTab === 'theory' && (
            <>
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
                <div className="sm:col-span-2">
                  <label className="block text-xs font-condensed font-bold text-[#cfc8dc] mb-1">
                    Matéria <span className="text-[#8a8299] font-normal">(opcional)</span>
                  </label>
                  <input
                    type="text"
                    maxLength={120}
                    value={subject}
                    onChange={(e) => setSubject(e.target.value)}
                    placeholder="Ex.: Português, Matemática, Direito..."
                    className="w-full bg-[#23202a] border border-[#3a3447] rounded px-3 py-2 text-sm text-[#f3f1f7] placeholder-[#6e677d] focus:outline-none focus:border-[#925cf3]"
                  />
                </div>

                <div>
                  <label className="block text-xs font-condensed font-bold text-[#cfc8dc] mb-1">
                    Tempo líquido (min)*
                  </label>
                  <input
                    type="text"
                    inputMode="numeric"
                    value={minutesInput}
                    onChange={(e) => setMinutesInput(e.target.value.replace(/[^0-9]/g, '').slice(0, 3))}
                    placeholder={`1-${MAX_STUDY_MINUTES_PER_ENTRY}`}
                    className="w-full bg-[#23202a] border border-[#3a3447] rounded px-3 py-2 text-sm text-[#ffbe5d] font-bold focus:outline-none focus:border-[#925cf3]"
                  />
                </div>
              </div>

              <div className="flex flex-wrap items-center gap-1.5">
                <span className="text-[11px] text-[#8a8299] mr-1">Tempo rápido:</span>
                {TIME_PRESETS.map((preset) => (
                  <button
                    key={preset}
                    type="button"
                    onClick={() => setMinutesInput(String(preset))}
                    className={`px-2 py-0.5 rounded text-[11px] font-condensed font-bold border transition cursor-pointer ${
                      parsedMinutes === preset
                        ? 'bg-[#6133b4] border-[#925cf3] text-white'
                        : 'bg-[#23202a] border-[#3a3447] text-[#a8a1b5] hover:text-white'
                    }`}
                  >
                    {preset}m
                  </button>
                ))}
              </div>
            </>
          )}

          {activeTab === 'questions' && (
            <>
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
                <div className="sm:col-span-2">
                  <label className="block text-xs font-condensed font-bold text-[#cfc8dc] mb-1">
                    Matéria <span className="text-[#8a8299] font-normal">(opcional)</span>
                  </label>
                  <input
                    type="text"
                    maxLength={120}
                    value={subject}
                    onChange={(e) => setSubject(e.target.value)}
                    placeholder="Ex.: Direito Constitucional, Física..."
                    className="w-full bg-[#23202a] border border-[#3a3447] rounded px-3 py-2 text-sm text-[#f3f1f7] placeholder-[#6e677d] focus:outline-none focus:border-[#925cf3]"
                  />
                </div>

                <div>
                  <label className="block text-xs font-condensed font-bold text-[#cfc8dc] mb-1">
                    Questões feitas*
                  </label>
                  <input
                    type="text"
                    inputMode="numeric"
                    value={questionsInput}
                    onChange={(e) => setQuestionsInput(e.target.value.replace(/[^0-9]/g, '').slice(0, 3))}
                    placeholder={`1-${MAX_STUDY_QUESTIONS_PER_ENTRY}`}
                    className="w-full bg-[#23202a] border border-[#3a3447] rounded px-3 py-2 text-sm text-[#24cc8f] font-bold focus:outline-none focus:border-[#925cf3]"
                  />
                </div>
              </div>

              <div className="flex flex-wrap items-center gap-1.5">
                <span className="text-[11px] text-[#8a8299] mr-1">Bateria rápida:</span>
                {QUESTION_PRESETS.map((preset) => (
                  <button
                    key={preset}
                    type="button"
                    onClick={() => setQuestionsInput(String(preset))}
                    className={`px-2 py-0.5 rounded text-[11px] font-condensed font-bold border transition cursor-pointer ${
                      parsedQuestions === preset
                        ? 'bg-[#6133b4] border-[#925cf3] text-white'
                        : 'bg-[#23202a] border-[#3a3447] text-[#a8a1b5] hover:text-white'
                    }`}
                  >
                    {preset}q
                  </button>
                ))}
              </div>
            </>
          )}

          {validationError && (
            <p className="text-[11px] font-condensed font-bold text-[#ff8b8e] bg-[#ff6165]/10 border border-[#ff6165]/40 rounded px-2.5 py-1.5">
              ⚠️ {validationError}
            </p>
          )}

          {/* Prévia em Tempo Real de Recompensa e Contra-Ataque */}
          <div className="bg-[#23202a] border border-[#342e40] rounded px-3 py-1.5 flex flex-wrap items-center justify-between gap-2 text-[11px] font-condensed">
            <span className="text-[#a8a1b5]">
              Estimativa base:
              {catchUpBonusPct > 0 && (
                <span className="ml-1.5 text-[#24cc8f] font-bold">
                  (⚡ +{catchUpBonusPct}% Catch-Up)
                </span>
              )}
            </span>
            {canSubmit ? (
              <div className="flex flex-wrap items-center gap-2.5 font-bold">
                <span className="text-[#ffbe5d]">+{preview.xp} XP</span>
                <span className="text-[#ffbe5d]">+{preview.gold} GP</span>
                <span className="text-[#50b5e9]">+{preview.mpGain} MP</span>
                <span className="text-[#24cc8f]">-{preview.bossDamage} Boss HP</span>
                <span className="text-[#ff8b8e]">-{preview.staminaLost} STA</span>
              </div>
            ) : (
              <span className="text-[#8a8299]">Informe um valor válido para ver a prévia</span>
            )}
          </div>

          <button
            type="submit"
            disabled={!canSubmit}
            className={`w-full flex items-center justify-center gap-2 py-2.5 rounded text-xs sm:text-sm font-condensed font-bold uppercase tracking-wider transition shadow-md ${
              canSubmit
                ? 'bg-[#6133b4] hover:bg-[#7241cc] text-white cursor-pointer'
                : 'bg-[#23202a] text-[#6e677d] border border-[#3a3447] cursor-not-allowed'
            }`}
          >
            <Plus className="w-4 h-4" />
            {disabled
              ? 'Registrando...'
              : activeTab === 'theory'
                ? 'Registrar Teoria & Atacar Boss'
                : 'Registrar Questões & Atacar Boss'}
          </button>
        </form>

        {/* Filtro rápido de registros */}
        {entries.length > 2 && (
          <div className="relative">
            <Search className="w-3.5 h-3.5 text-[#8a8299] absolute left-3 top-1/2 -translate-y-1/2" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Filtrar histórico por matéria ou tema..."
              className="w-full bg-[#1a181d] border border-[#3a3447] rounded pl-8 pr-3 py-1.5 text-xs text-[#f3f1f7] placeholder-[#6e677d] focus:outline-none focus:border-[#925cf3]"
            />
          </div>
        )}

        {/* Lista de Cartões Estilo Habitica Task Card */}
        <div className="space-y-2 max-h-80 overflow-y-auto pr-0.5">
          {filteredEntries.length === 0 ? (
            <div className="bg-[#1a181d]/60 border border-dashed border-[#3a3447] rounded-md py-8 px-4 text-center">
              <p className="text-xs text-[#8a8299]">
                Nenhum estudo registrado.
              </p>
            </div>
          ) : (
            filteredEntries.map((entry) => (
              <div
                key={entry.id}
                className="group flex items-stretch bg-[#2c2836] hover:bg-[#322d3d] border border-[#3a3447] rounded-md overflow-hidden transition shadow-sm"
              >
                <div className="w-10 bg-[#ffbe5d] flex items-center justify-center shrink-0 text-[#1a181d]">
                  <Check className="w-5 h-5 stroke-[2.5]" />
                </div>

                <div className="flex-1 px-3 py-2.5 min-w-0 flex items-center justify-between gap-2">
                  <div className="min-w-0">
                    <p
                      className={`text-sm font-medium truncate ${
                        entry.subject.trim() ? 'text-white' : 'text-[#cfc8dc]'
                      }`}
                    >
                      {getStudyDisplayTitle(entry)}
                    </p>
                    <div className="flex flex-wrap items-center gap-2 mt-1 text-[11px]">
                      {entry.minutes > 0 && (
                        <span className="inline-flex items-center gap-1 px-1.5 py-0.2 rounded bg-[#1a181d] text-[#ffbe5d] font-condensed font-bold">
                          <Clock className="w-3 h-3" />
                          {entry.minutes} min
                        </span>
                      )}
                      {entry.didQuestions && entry.questionsDone > 0 && (
                        <span className="inline-flex items-center gap-1 px-1.5 py-0.2 rounded bg-[#1a181d] text-[#24cc8f] font-condensed font-bold">
                          <CheckCircle2 className="w-3 h-3" />
                          {entry.questionsDone} questões feitas
                        </span>
                      )}
                      <span
                        className="text-[#8a8299] whitespace-nowrap tabular-nums"
                        title={formatFullDateTime(entry.loggedAt)}
                      >
                        {formatShortDateTime(entry.loggedAt, entry.createdAt)}
                      </span>
                    </div>
                  </div>

                  <span
                    className="p-1.5 rounded text-[#6e677d] shrink-0"
                    title="Registro contabilizado no combate (não removível)"
                  >
                    <Lock className="w-3.5 h-3.5" />
                  </span>
                </div>
              </div>
            ))
          )}
        </div>
      </div>
    </section>
  );
}
