'use client';

import React, { useEffect, useState } from 'react';
import { Calendar, CheckCircle2, Clock, Crown, Gift, ScrollText, Sparkles, Sun, Target } from 'lucide-react';
import {
  getCycleTimeRemaining,
  getQuestXpForLevel,
  MONTHLY_CHEST_TIERS,
  MonthlyChestTier,
  PendingMonthlyChest,
  QuestCycle,
  QuestProgressItem,
} from '@/lib/game/quests';

interface QuestsPanelProps {
  level: number;
  dailyQuests: QuestProgressItem[];
  weeklyQuests: QuestProgressItem[];
  monthlyQuests: QuestProgressItem[];
  monthlyBonusClaimed: boolean;
  pendingMonthlyChests?: PendingMonthlyChest[];
  totalQuestsCompleted: number;
  dailyKey: string;
  weeklyKey: string;
  monthlyKey: string;
  nowTs?: number | null;
  onClaimQuest: (questId: string, cycle: QuestCycle) => void;
  onClaimMonthlyBonus: () => void;
  onClaimPendingChest?: (monthKey: string) => void;
  onPeriodTick?: () => void;
}

function CycleTimerBadge({
  cycle,
  nowMs,
}: {
  cycle: QuestCycle;
  nowMs: number | null;
}) {
  if (nowMs === null) return null;
  const { label, isUrgent, isCritical } = getCycleTimeRemaining(cycle, new Date(nowMs));
  return (
    <span
      className={`inline-flex items-center gap-1 px-2 py-0.5 rounded border text-[11px] font-condensed font-bold tabular-nums ${
        isCritical
          ? 'bg-[#ff6165]/20 border-[#ff6165] text-[#ff8b8e] animate-pulse'
          : isUrgent
          ? 'bg-[#ffbe5d]/15 border-[#ffbe5d]/60 text-[#ffbe5d]'
          : 'bg-[#1a181d] border-[#3a3447] text-[#cfc8dc]'
      }`}
      title="Tempo restante até o reset deste ciclo (Horário de Brasília)"
    >
      <Clock className="w-3 h-3" />
      Restam {label}
    </span>
  );
}

function RewardChips({ item }: { item: QuestProgressItem }) {
  const { reward, cycle } = item.def;
  return (
    <div className="flex flex-wrap items-center gap-1.5 text-[11px] font-condensed font-bold">
      <span className="px-2 py-0.5 rounded bg-[#24cc8f]/15 text-[#24cc8f] border border-[#24cc8f]/30">
        +{item.scaledXp} XP
      </span>
      <span className="px-2 py-0.5 rounded bg-[#ffbe5d]/15 text-[#ffbe5d] border border-[#ffbe5d]/30">
        +{reward.gold} GP
      </span>
      {reward.eggOrPotionChance && (
        <span className="px-2 py-0.5 rounded bg-[#925cf3]/20 text-[#d6c7ff] border border-[#925cf3]/40">
          {Math.round(reward.eggOrPotionChance * 100)}% Ovo/Poção
        </span>
      )}
      {reward.guaranteedEggOrPotion && (
        <span className="px-2 py-0.5 rounded bg-[#925cf3]/20 text-[#d6c7ff] border border-[#925cf3]/40">
          1 Ovo ou Poção
        </span>
      )}
      {(reward.eggs || reward.potions) && (
        <span className="px-2 py-0.5 rounded bg-[#925cf3]/20 text-[#d6c7ff] border border-[#925cf3]/40">
          +{reward.eggs ?? 0} Ovo, +{reward.potions ?? 0} Poção
        </span>
      )}
      {cycle === 'weekly' && (
        <span className="px-2 py-0.5 rounded bg-[#50b5e9]/15 text-[#50b5e9] border border-[#50b5e9]/35">
          15% Equipamento
        </span>
      )}
    </div>
  );
}

function QuestCard({
  item,
  onClaim,
}: {
  item: QuestProgressItem;
  onClaim: () => void;
}) {
  const canClaim = item.completed && !item.claimed;

  return (
    <div
      className={`rounded-md border p-4 transition shadow-md flex flex-col justify-between gap-3 ${
        item.claimed
          ? 'bg-[#1f1c26] border-[#24cc8f]/40 opacity-85'
          : canClaim
          ? 'bg-[#282138] border-[#ffbe5d] shadow-[#ffbe5d]/10'
          : 'bg-[#23202a] border-[#342e40]'
      }`}
    >
      <div className="space-y-2.5">
        <div className="flex items-start justify-between gap-2">
          <div className="flex items-start gap-2.5">
            <span className="text-2xl leading-none shrink-0 mt-0.5">{item.def.icon}</span>
            <div>
              <h3 className="font-condensed font-bold text-sm sm:text-base text-white leading-snug">
                {item.def.title}
              </h3>
              <p className="text-xs text-[#a8a1b5] mt-0.5">{item.def.description}</p>
            </div>
          </div>

          {item.claimed ? (
            <span className="shrink-0 inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-[#24cc8f]/20 text-[#24cc8f] border border-[#24cc8f]/40 text-[10px] font-condensed font-bold uppercase">
              <CheckCircle2 className="w-3 h-3" />
              Resgatada
            </span>
          ) : item.completed ? (
            <span className="shrink-0 inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-[#ffbe5d]/20 text-[#ffbe5d] border border-[#ffbe5d]/40 text-[10px] font-condensed font-bold">
              Pronta
            </span>
          ) : (
            <span className="shrink-0 px-2 py-0.5 rounded-full bg-[#1a181d] text-[#a8a1b5] border border-[#3a3447] text-[10px] font-condensed font-bold tabular-nums">
              {item.pct}%
            </span>
          )}
        </div>

        {/* Barra de progresso */}
        <div className="space-y-1">
          <div className="flex items-center justify-between text-xs font-condensed font-bold">
            <span className="text-[#cfc8dc]">Progresso</span>
            <span className={item.completed ? 'text-[#24cc8f]' : 'text-[#ffbe5d]'}>
              {item.displayCurrent} / {item.displayTarget}
            </span>
          </div>
          <div className="w-full h-2.5 rounded-full bg-[#1a181d] border border-[#3a3447] overflow-hidden">
            <div
              className={`h-full transition-all duration-300 ${
                item.completed
                  ? 'bg-gradient-to-r from-[#24cc8f] to-[#50e3c2]'
                  : 'bg-gradient-to-r from-[#6133b4] to-[#925cf3]'
              }`}
              style={{ width: `${item.pct}%` }}
            />
          </div>
        </div>
      </div>

      <div className="pt-2 border-t border-[#342e40] flex flex-wrap items-center justify-between gap-2">
        <RewardChips item={item} />

        {canClaim && (
          <button
            onClick={onClaim}
            className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded bg-[#ffbe5d] hover:brightness-110 text-[#1a181d] text-xs font-condensed font-bold uppercase tracking-wider transition shadow cursor-pointer"
          >
            <Gift className="w-3.5 h-3.5" />
            Resgatar
          </button>
        )}
      </div>
    </div>
  );
}

export function QuestsPanel({
  level,
  dailyQuests,
  weeklyQuests,
  monthlyQuests,
  monthlyBonusClaimed,
  pendingMonthlyChests = [],
  totalQuestsCompleted,
  dailyKey,
  weeklyKey,
  monthlyKey,
  nowTs,
  onClaimQuest,
  onClaimMonthlyBonus,
  onClaimPendingChest,
  onPeriodTick,
}: QuestsPanelProps) {
  const [tab, setTab] = useState<'all' | QuestCycle>('all');
  const [localNowMs, setLocalNowMs] = useState<number | null>(null);
  const nowMs = nowTs ?? localNowMs;

  useEffect(() => {
    const initId = setTimeout(() => setLocalNowMs(Date.now()), 0);
    const id = setInterval(() => {
      const t = Date.now();
      setLocalNowMs(t);
      if (getCycleTimeRemaining('daily', new Date(t)).totalMs <= 1000) {
        onPeriodTick?.();
      }
    }, 1000);
    return () => {
      clearTimeout(initId);
      clearInterval(id);
    };
  }, [onPeriodTick]);

  const monthlyTotal = monthlyQuests.length || 4;
  const monthlyCompletedCount = monthlyQuests.filter((q) => q.completed).length;
  const currentChestTier =
    monthlyCompletedCount >= 1
      ? (Math.min(4, monthlyCompletedCount) as MonthlyChestTier)
      : null;
  const currentChestSpec = currentChestTier ? MONTHLY_CHEST_TIERS[currentChestTier] : null;
  const allMonthlyDone = monthlyQuests.length === 4 && monthlyCompletedCount === 4;
  const canClaimBonus = allMonthlyDone && !monthlyBonusClaimed;
  const readyCount =
    [...dailyQuests, ...weeklyQuests, ...monthlyQuests].filter((q) => q.completed && !q.claimed)
      .length +
    (canClaimBonus ? 1 : 0) +
    pendingMonthlyChests.length;

  return (
    <main className="max-w-7xl w-full mx-auto px-4 pt-4 pb-8 space-y-4">
      {/* Cabeçalho Missões */}
      <section className="bg-[#23202a] border border-[#342e40] rounded-md overflow-hidden shadow-lg">
        <div className="bg-[#2c2836] border-b border-[#3a3447] px-4 py-3 flex flex-wrap items-center justify-between gap-3">
          <div className="flex items-center gap-2.5">
            <ScrollText className="w-5 h-5 text-[#ffbe5d]" />
            <h2 className="font-condensed font-bold text-base sm:text-lg text-white leading-none">
              Missões
            </h2>
          </div>

          <div className="flex flex-wrap items-center gap-2 text-xs font-condensed font-bold">
            {readyCount > 0 && (
              <span className="px-2.5 py-1 rounded-full bg-[#ffbe5d]/20 border border-[#ffbe5d] text-[#ffbe5d]">
                {readyCount} {readyCount === 1 ? 'recompensa pronta' : 'recompensas prontas'}
              </span>
            )}
            <span className="px-2.5 py-1 rounded bg-[#1a181d] border border-[#3a3447] text-[#d6c7ff]">
              {totalQuestsCompleted} {totalQuestsCompleted === 1 ? 'missão concluída' : 'missões concluídas'}
            </span>
          </div>
        </div>

        {/* Filtro de Ciclo */}
        <div className="px-4 py-2.5 bg-[#1a181d] border-b border-[#342e40] flex flex-wrap gap-2">
          {[
            { id: 'all' as const, label: 'Todas' },
            { id: 'daily' as const, label: 'Diária (1/4)' },
            { id: 'weekly' as const, label: 'Semanais (2/4)' },
            { id: 'monthly' as const, label: 'Mensais (4/4)' },
          ].map((btn) => (
            <button
              key={btn.id}
              onClick={() => setTab(btn.id)}
              className={`px-3 py-1.5 rounded text-xs font-condensed font-bold uppercase tracking-wide transition cursor-pointer ${
                tab === btn.id
                  ? 'bg-[#6133b4] text-white border border-[#925cf3]'
                  : 'bg-[#23202a] text-[#a8a1b5] border border-[#342e40] hover:text-white'
              }`}
            >
              {btn.label}
            </button>
          ))}
        </div>
      </section>

      {/* Banners de Baús Pendentes de Meses Anteriores */}
      {pendingMonthlyChests.map((chest) => {
        const chestSpec = MONTHLY_CHEST_TIERS[chest.tier];
        if (!chestSpec) return null;
        return (
          <section
            key={chest.monthKey}
            className={`rounded-md border-2 ${chestSpec.borderClass} bg-gradient-to-r from-[#36205d] to-[#23202a] p-4 flex flex-wrap items-center justify-between gap-3 shadow-lg`}
          >
            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-md bg-[#1a181d] border border-[#ffbe5d]/50 flex items-center justify-center shrink-0">
                <Crown className={`w-5 h-5 ${chestSpec.textClass}`} />
              </div>
              <div>
                <h3 className={`font-condensed font-bold text-sm sm:text-base ${chestSpec.textClass}`}>
                  {chestSpec.name} de {chest.monthKey} pronto para abrir!
                </h3>
                <p className="text-xs text-[#cfc8dc]">
                  Você fechou {chest.tier}/{monthlyTotal} metas no mês ({chest.monthKey}): +{getQuestXpForLevel(chestSpec.xp, level)} XP, +{chestSpec.gold} GP, +{chestSpec.eggs} Ovo, +{chestSpec.potions} Poção e {chestSpec.equipDesc}.
                </p>
              </div>
            </div>
            <button
              onClick={() => onClaimPendingChest?.(chest.monthKey)}
              className="inline-flex items-center gap-1.5 px-4 py-2 rounded bg-[#ffbe5d] hover:brightness-110 text-[#1a181d] text-xs font-condensed font-bold uppercase tracking-wider transition shadow cursor-pointer"
            >
              <Sparkles className="w-4 h-4" />
              Abrir {chestSpec.name}
            </button>
          </section>
        );
      })}

      {/* 1. Missão Diária (1 sorteada dentre as 4) */}
      {(tab === 'all' || tab === 'daily') && (
        <section className="space-y-2.5">
          <div className="flex flex-wrap items-center justify-between gap-2 px-1">
            <div className="flex items-center gap-2">
              <Sun className="w-4 h-4 text-[#ffbe5d]" />
              <h3 className="font-condensed font-bold text-sm sm:text-base uppercase tracking-wider text-white">
                Missão Diária Sorteada
              </h3>
              <span className="text-[11px] font-condensed text-[#a8a1b5] bg-[#23202a] border border-[#342e40] px-2 py-0.5 rounded">
                1 de {monthlyTotal} · {dailyKey}
              </span>
            </div>
            <CycleTimerBadge cycle="daily" nowMs={nowMs} />
          </div>

          <div className="grid grid-cols-1 gap-3">
            {dailyQuests.map((item) => (
              <QuestCard
                key={item.def.id}
                item={item}
                onClaim={() => onClaimQuest(item.def.id, 'daily')}
              />
            ))}
          </div>
        </section>
      )}

      {/* 2. Missões Semanais (2 sorteadas dentre as 4) */}
      {(tab === 'all' || tab === 'weekly') && (
        <section className="space-y-2.5">
          <div className="flex flex-wrap items-center justify-between gap-2 px-1">
            <div className="flex items-center gap-2">
              <Calendar className="w-4 h-4 text-[#925cf3]" />
              <h3 className="font-condensed font-bold text-sm sm:text-base uppercase tracking-wider text-white">
                Missões Semanais Sorteadas
              </h3>
              <span className="text-[11px] font-condensed text-[#a8a1b5] bg-[#23202a] border border-[#342e40] px-2 py-0.5 rounded">
                2 de {monthlyTotal} · {weeklyKey}
              </span>
            </div>
            <CycleTimerBadge cycle="weekly" nowMs={nowMs} />
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
            {weeklyQuests.map((item) => (
              <QuestCard
                key={item.def.id}
                item={item}
                onClaim={() => onClaimQuest(item.def.id, 'weekly')}
              />
            ))}
          </div>
        </section>
      )}

      {/* 3. Metas Mensais (Todas as 4 fixas no mês) */}
      {(tab === 'all' || tab === 'monthly') && (
        <section className="space-y-3">
          <div className="flex flex-wrap items-center justify-between gap-2 px-1">
            <div className="flex items-center gap-2">
              <Target className="w-4 h-4 text-[#24cc8f]" />
              <h3 className="font-condensed font-bold text-sm sm:text-base uppercase tracking-wider text-white">
                Metas Mensais de Evolução
              </h3>
              <span className="text-[11px] font-condensed text-[#a8a1b5] bg-[#23202a] border border-[#342e40] px-2 py-0.5 rounded">
                Todas as {monthlyTotal} ativas · {monthlyKey}
              </span>
            </div>
            <div className="flex items-center gap-2">
              <span className="text-xs font-condensed font-bold text-[#24cc8f]">
                {monthlyCompletedCount}/{monthlyTotal} concluídas
              </span>
              <CycleTimerBadge cycle="monthly" nowMs={nowMs} />
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
            {monthlyQuests.map((item) => (
              <QuestCard
                key={item.def.id}
                item={item}
                onClaim={() => onClaimQuest(item.def.id, 'monthly')}
              />
            ))}
          </div>

          {/* Card Baú de Honra Progressivo (1/4 Incomum -> 4/4 Lendário) */}
          <div
            className={`rounded-md border p-4 space-y-3 transition ${
              monthlyBonusClaimed
                ? 'bg-[#1f1c26] border-[#24cc8f]/40 opacity-85'
                : canClaimBonus
                  ? 'bg-gradient-to-r from-[#36205d] to-[#282138] border-[#ffbe5d] shadow-lg'
                  : currentChestSpec
                    ? `bg-[#1f1c26] ${currentChestSpec.borderClass}`
                    : 'bg-[#1a181d] border-[#342e40]'
            }`}
          >
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div className="flex items-center gap-3">
                <div className="w-10 h-10 rounded-md bg-[#271b3d] border border-[#ffbe5d]/50 flex items-center justify-center shrink-0">
                  <Crown className={`w-5 h-5 ${currentChestSpec?.textClass ?? 'text-[#8a8299]'}`} />
                </div>
                <div>
                  <h4 className="font-condensed font-bold text-sm sm:text-base text-white flex items-center gap-2">
                    Baú de Honra do Mês:{' '}
                    <span className={currentChestSpec?.textClass ?? 'text-[#8a8299]'}>
                      {currentChestSpec ? `${currentChestSpec.name} (${monthlyCompletedCount}/${monthlyTotal})` : `Bloqueado (0/${monthlyTotal})`}
                    </span>
                  </h4>
                  <p className="text-xs text-[#a8a1b5]">
                    {currentChestSpec ? (
                      <>
                        Loot atual:{' '}
                        <span className="text-[#24cc8f] font-bold">
                          +{getQuestXpForLevel(currentChestSpec.xp, level)} XP
                        </span>
                        , <span className="text-[#ffbe5d] font-bold">+{currentChestSpec.gold} GP</span>,{' '}
                        <span className="text-[#d6c7ff] font-bold">
                          +{currentChestSpec.eggs} Ovo, +{currentChestSpec.potions} Poção
                        </span>{' '}
                        e <span className="text-[#d6c7ff] font-bold">{currentChestSpec.equipDesc}</span>.
                      </>
                    ) : (
                      `Conclua de 1 a ${monthlyTotal} metas mensais para evoluir seu único Baú do mês (até Lendário garantido no ${monthlyTotal}/${monthlyTotal})!`
                    )}
                  </p>
                </div>
              </div>

              {monthlyBonusClaimed ? (
                <span className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded bg-[#24cc8f]/20 text-[#24cc8f] border border-[#24cc8f]/40 text-xs font-condensed font-bold uppercase">
                  <CheckCircle2 className="w-4 h-4" />
                  Baú Resgatado
                </span>
              ) : canClaimBonus ? (
                <button
                  onClick={onClaimMonthlyBonus}
                  className="inline-flex items-center gap-1.5 px-4 py-2 rounded bg-[#ffbe5d] hover:brightness-110 text-[#1a181d] text-xs font-condensed font-bold uppercase tracking-wider transition shadow cursor-pointer"
                >
                  <Sparkles className="w-4 h-4" />
                  Abrir Baú Lendário
                </button>
              ) : (
                <span className="px-3 py-1.5 rounded bg-[#23202a] border border-[#3a3447] text-xs font-condensed font-bold text-[#a8a1b5]">
                  {monthlyCompletedCount === 0
                    ? 'Falta 1 meta p/ Incomum'
                    : 'Evoluindo · Abre ao fechar 4/4 ou fim do mês'}
                </span>
              )}
            </div>

            {/* Trilha de 4 Graus do Baú */}
            <div className="grid grid-cols-4 gap-1.5 pt-1">
              {([1, 2, 3, 4] as MonthlyChestTier[]).map((t) => {
                const spec = MONTHLY_CHEST_TIERS[t];
                const reached = monthlyCompletedCount >= t;
                return (
                  <div
                    key={t}
                    className={`rounded border px-2 py-1.5 text-center transition ${
                      reached
                        ? `bg-[#282138] ${spec.borderClass}`
                        : 'bg-[#1a181d]/60 border-[#2c2836] opacity-55'
                    }`}
                  >
                    <div className={`text-[10px] font-condensed font-bold uppercase ${reached ? spec.textClass : 'text-[#8a8299]'}`}>
                      {t}/4 {spec.rarityLabel}
                    </div>
                  </div>
                );
              })}
            </div>
          </div>
        </section>
      )}
    </main>
  );
}

interface QuestsSummaryStripProps {
  dailyQuest?: QuestProgressItem;
  readyCount: number;
  onOpenQuests: () => void;
  onClaimDaily: (questId: string) => void;
}

export function QuestsSummaryStrip({
  dailyQuest,
  readyCount,
  onOpenQuests,
  onClaimDaily,
}: QuestsSummaryStripProps) {
  const [nowMs, setNowMs] = useState<number | null>(null);

  useEffect(() => {
    const initId = setTimeout(() => setNowMs(Date.now()), 0);
    const id = setInterval(() => setNowMs(Date.now()), 1000);
    return () => {
      clearTimeout(initId);
      clearInterval(id);
    };
  }, []);

  if (!dailyQuest) return null;
  const canClaimDaily = dailyQuest.completed && !dailyQuest.claimed;

  return (
    <div className="max-w-7xl w-full mx-auto px-4 pt-3">
      <div className="bg-[#23202a] border border-[#342e40] rounded-md px-3.5 py-2.5 flex flex-wrap items-center justify-between gap-3 shadow">
        <div className="flex items-center gap-2.5 min-w-0 flex-1">
          <span className="text-lg leading-none shrink-0">{dailyQuest.def.icon}</span>
          <div className="min-w-0 flex-1">
            <div className="flex flex-wrap items-center gap-2">
              <span className="text-xs sm:text-sm font-condensed font-bold text-white truncate">
                {dailyQuest.def.title}
              </span>
              <span
                className={`text-xs font-condensed font-bold tabular-nums ${
                  dailyQuest.completed ? 'text-[#24cc8f]' : 'text-[#ffbe5d]'
                }`}
              >
                ({dailyQuest.displayCurrent} / {dailyQuest.displayTarget})
              </span>
              <CycleTimerBadge cycle="daily" nowMs={nowMs} />
            </div>
            <div className="w-full max-w-md h-1.5 rounded-full bg-[#1a181d] border border-[#3a3447] overflow-hidden mt-1.5">
              <div
                className={`h-full transition-all duration-300 ${
                  dailyQuest.completed ? 'bg-[#24cc8f]' : 'bg-[#925cf3]'
                }`}
                style={{ width: `${dailyQuest.pct}%` }}
              />
            </div>
          </div>
        </div>

        <div className="flex items-center gap-2 shrink-0">
          {canClaimDaily && (
            <button
              onClick={() => onClaimDaily(dailyQuest.def.id)}
              className="inline-flex items-center gap-1 px-2.5 py-1.5 rounded bg-[#ffbe5d] hover:brightness-110 text-[#1a181d] text-[11px] font-condensed font-bold uppercase tracking-wide cursor-pointer"
            >
              <Gift className="w-3.5 h-3.5" />
              Resgatar
            </button>
          )}
          <button
            onClick={onOpenQuests}
            className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded bg-[#36205d] hover:bg-[#432874] border border-[#6133b4] text-[#e2d8ff] text-[11px] font-condensed font-bold uppercase tracking-wide transition cursor-pointer"
          >
            <ScrollText className="w-3.5 h-3.5 text-[#ffbe5d]" />
            Missões
            {readyCount > 0 && (
              <span className="px-1.5 py-0.2 rounded-full bg-[#ffbe5d] text-[#1a181d] text-[10px] font-extrabold">
                {readyCount}
              </span>
            )}
          </button>
        </div>
      </div>
    </div>
  );
}
