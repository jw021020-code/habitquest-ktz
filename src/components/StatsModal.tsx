'use client';

import React, { useRef, useState } from 'react';
import { BarChart3, Database, Download, Plus, RotateCcw, Trophy, Upload, X } from 'lucide-react';
import {
  ACHIEVEMENT_CATEGORIES,
  AchievementCategory,
  ACHIEVEMENTS,
  buildAchievementContext,
  HeroMetrics,
} from '@/lib/game/achievements';
import { Attributes, PlayableHeroClass } from '@/lib/game/items';
import { getClassFamily, REBIRTH_MIN_LEVEL } from '@/lib/game/classes';
import {
  computeConMitigation,
  computeCritBreakdown,
  computeDropChance,
  computeEffectiveSkillMpCost,
  computeIntSkillPowerMult,
} from '@/lib/game/formulas';
import { DeckBonusSummary } from '@/lib/game/universes';
import { StudyEntry } from './StudyLogCard';
import { WorkoutEntry } from './WorkoutLogCard';

interface StatsModalProps {
  open: boolean;
  onClose: () => void;
  isAuthenticated?: boolean;
  level: number;
  heroClass?: PlayableHeroClass;
  shadowCharges?: number;
  deckBonuses?: DeckBonusSummary;
  rebirths: number;
  unallocatedPoints: number;
  petsCount: number;
  attributes: Attributes;
  metrics: HeroMetrics;
  studyEntries?: StudyEntry[];
  workoutEntries?: WorkoutEntry[];
  onAllocateStat: (stat: keyof Attributes, amount?: number) => void;
  onRebirth: () => void;
  redestinyScrollAvailable?: boolean;
  onUseRedestinyScroll?: () => void;
  onResetLocal?: () => void;
  onExportSave: () => void;
  onImportSave: (jsonText: string) => void;
}

type ProfileTab = 'stats' | 'achievements' | 'backup';

export function StatsModal({
  open,
  onClose,
  isAuthenticated = false,
  level,
  heroClass = 'apprentice',
  shadowCharges = 0,
  deckBonuses,
  rebirths,
  unallocatedPoints,
  petsCount,
  attributes,
  metrics,
  studyEntries = [],
  workoutEntries = [],
  onAllocateStat,
  onRebirth,
  redestinyScrollAvailable = false,
  onUseRedestinyScroll,
  onResetLocal,
  onExportSave,
  onImportSave,
}: StatsModalProps) {
  const fileInputRef = useRef<HTMLInputElement>(null);
  const [tab, setTab] = useState<ProfileTab>('stats');
  const [achFilter, setAchFilter] = useState<'all' | AchievementCategory>('all');
  const [confirmRebirth, setConfirmRebirth] = useState(false);
  const [confirmRedestiny, setConfirmRedestiny] = useState(false);
  const [confirmResetLocal, setConfirmResetLocal] = useState(false);

  if (!open) return null;

  const ctx = buildAchievementContext(level, metrics, studyEntries, workoutEntries);
  const unlockedCount = ACHIEVEMENTS.filter((a) => a.check(ctx)).length;
  const filteredAchievements = ACHIEVEMENTS.filter(
    (a) => achFilter === 'all' || a.category === achFilter
  );

  const critInfo = computeCritBreakdown(
    heroClass,
    attributes,
    { shadowCharges },
    deckBonuses
  );
  const critPct = Math.round(critInfo.critChance * 100);
  const overcapBonusPct = Math.round(critInfo.bossCritDamageBonus * 100);
  const conMitigationPct = Math.round((1 - computeConMitigation(attributes.con)) * 100);
  const classFamily = getClassFamily(heroClass);
  const classGoldMult =
    heroClass === 'treasure_hunter'
      ? 1.2
      : heroClass === 'herald' || classFamily === 'rogue'
        ? 1.1
        : 1.0;
  const deckGoldMult = 1 + (deckBonuses?.goldPct ?? 0) / 100;
  const goldBonusPct = Math.round(((1 + attributes.per * 0.02) * classGoldMult * deckGoldMult - 1) * 100);
  const dropChancePct = Math.round(
    computeDropChance(attributes.per, deckBonuses?.dropChancePct ?? 0) * 100
  );
  const skillPowerMult = computeIntSkillPowerMult(attributes.int, heroClass);
  const mpDiscountPct = Math.round(
    (1 - computeEffectiveSkillMpCost(100, attributes.int) / 100) * 100
  );

  const handleFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    const text = await file.text();
    onImportSave(text);
    e.target.value = '';
  };

  return (
    <div className="fixed inset-0 z-50 bg-black/75 backdrop-blur-sm flex items-center justify-center p-4 select-none">
      <div className="bg-[#23202a] border border-[#432874] rounded-md w-full max-w-2xl max-h-[90vh] flex flex-col overflow-hidden shadow-2xl">
        {/* Cabeçalho Roxo Estilo Habitica Modal */}
        <div className="bg-[#432874] px-4 py-3 flex items-center justify-between border-b border-[#36205d]">
          <div className="flex items-center gap-2">
            <Trophy className="w-4 h-4 text-[#ffbe5d]" />
            <h2 className="font-condensed font-bold text-base uppercase tracking-wide text-white">
              Perfil do Herói: Atributos e Conquistas
            </h2>
          </div>
          <button
            onClick={onClose}
            className="p-1 rounded hover:bg-black/20 text-white/80 hover:text-white"
            aria-label="Fechar"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Sub-abas Estilo Perfil do Habitica */}
        <div className="grid grid-cols-3 bg-[#36205d] border-b border-[#271b3d] text-xs font-condensed font-bold uppercase tracking-wider">
          <button
            onClick={() => setTab('stats')}
            className={`py-2.5 flex items-center justify-center gap-1.5 border-b-2 transition ${
              tab === 'stats'
                ? 'border-[#ffbe5d] bg-[#271b3d]/70 text-white'
                : 'border-transparent text-[#d6c7ff]/80 hover:text-white'
            }`}
          >
            <BarChart3 className="w-3.5 h-3.5 text-[#ffbe5d]" />
            Atributos {unallocatedPoints > 0 ? `(+${unallocatedPoints})` : ''}
          </button>
          <button
            onClick={() => setTab('achievements')}
            className={`py-2.5 flex items-center justify-center gap-1.5 border-b-2 transition ${
              tab === 'achievements'
                ? 'border-[#ffbe5d] bg-[#271b3d]/70 text-white'
                : 'border-transparent text-[#d6c7ff]/80 hover:text-white'
            }`}
          >
            <Trophy className="w-3.5 h-3.5 text-[#24cc8f]" />
            Conquistas ({unlockedCount}/{ACHIEVEMENTS.length})
          </button>
          <button
            onClick={() => setTab('backup')}
            className={`py-2.5 flex items-center justify-center gap-1.5 border-b-2 transition ${
              tab === 'backup'
                ? 'border-[#ffbe5d] bg-[#271b3d]/70 text-white'
                : 'border-transparent text-[#d6c7ff]/80 hover:text-white'
            }`}
          >
            <Database className="w-3.5 h-3.5 text-[#50b5e9]" />
            Backup & Orbe
          </button>
        </div>

        <div className="p-4 space-y-4 overflow-y-auto">
          {tab === 'stats' && (
            <>
              {/* Atributos + Distribuição de Pontos Estilo Habitica */}
              <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3.5 space-y-3">
                <div className="flex items-center justify-between text-xs">
                  <span className="text-[#cfc8dc] font-condensed font-bold uppercase tracking-wider">
                    Atributos Totais (Equipamentos + Forja + Deck + Buffs + Nível)
                  </span>
                  <span className="font-condensed font-bold text-[#24cc8f]">
                    Pontos Livres: {unallocatedPoints}
                  </span>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                  {(
                    [
                      {
                        key: 'str',
                        label: 'Força (STR)',
                        desc: '+2.0% dano ao Boss em atividades, escala Crítico (curva suave) e golpes físicos.',
                        val: attributes.str,
                        color: 'text-rose-300',
                      },
                      {
                        key: 'int',
                        label: 'Inteligência (INT)',
                        desc: '+1.4% dano em atividades, Poder de Skills (até +60%), Eficiência Arcana (até -15% custo MP) e +0.5 Max MP/pt.',
                        val: attributes.int,
                        color: 'text-sky-300',
                      },
                      {
                        key: 'con',
                        label: 'Constituição (CON)',
                        desc: '+2 Max Estamina/pt, +1.2% dano em atividades e mitigação suave de dano (até -75%).',
                        val: attributes.con,
                        color: 'text-emerald-300',
                      },
                      {
                        key: 'per',
                        label: 'Percepção (PER)',
                        desc: '+2.0% Ouro/pt, escala Crítico (curva suave + Overcap em Boss), +1.0% dano e chance de Drops (até 50%).',
                        val: attributes.per,
                        color: 'text-amber-300',
                      },
                    ] as {
                      key: keyof Attributes;
                      label: string;
                      desc: string;
                      val: number;
                      color: string;
                    }[]
                  ).map((st) => (
                    <div
                      key={st.key}
                      className="bg-[#23202a] border border-[#3a3447] rounded-md p-3 flex items-center justify-between gap-3"
                    >
                      <div>
                        <div className={`text-xs font-condensed font-bold uppercase ${st.color}`}>
                          {st.label}
                        </div>
                        <div className="text-xl font-condensed font-bold text-white tabular-nums my-0.5">
                          {st.val}
                        </div>
                        <div className="text-[11px] text-[#a8a1b5]">{st.desc}</div>
                      </div>
                      {unallocatedPoints > 0 && (
                        <div className="flex flex-col gap-1 shrink-0">
                          <button
                            onClick={() => onAllocateStat(st.key, 1)}
                            className="px-2.5 py-1.5 rounded bg-[#24cc8f] hover:brightness-110 text-[#1a181d] font-condensed font-bold text-xs flex items-center justify-center gap-0.5 cursor-pointer"
                            title={`Adicionar +1 em ${st.label}`}
                          >
                            <Plus className="w-3 h-3" />1
                          </button>
                          {unallocatedPoints >= 5 && (
                            <button
                              onClick={() => onAllocateStat(st.key, 5)}
                              className="px-2.5 py-1 rounded bg-[#ffbe5d] hover:brightness-110 text-[#1a181d] font-condensed font-extrabold text-[11px] flex items-center justify-center gap-0.5 cursor-pointer"
                              title={`Adicionar +5 em ${st.label}`}
                            >
                              <Plus className="w-3 h-3" />5
                            </button>
                          )}
                        </div>
                      )}
                    </div>
                  ))}
                </div>

                {/* Painel de Efeitos Derivados de Combate (QoL v3.2.0) */}
                <div className="border-t border-[#342e40] pt-3">
                  <div className="text-[11px] font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] mb-2">
                    Efeitos Atuais de Combate
                  </div>
                  <div className="grid grid-cols-2 sm:grid-cols-3 gap-2 text-[11px] font-condensed">
                    <div className="bg-[#23202a] border border-[#3a3447] rounded px-2.5 py-1.5">
                      <div className="text-[#a8a1b5]">Crítico (teto 60%)</div>
                      <div className="font-bold text-rose-300">
                        {critPct}% / 60%
                        {overcapBonusPct > 0 && (
                          <span className="text-[#ffbe5d] ml-1">
                            (+{overcapBonusPct}% Dano Boss)
                          </span>
                        )}
                      </div>
                    </div>
                    <div className="bg-[#23202a] border border-[#3a3447] rounded px-2.5 py-1.5">
                      <div className="text-[#a8a1b5]">Mitigação (CON)</div>
                      <div className="font-bold text-emerald-300">-{conMitigationPct}% Dano STA</div>
                    </div>
                    <div className="bg-[#23202a] border border-[#3a3447] rounded px-2.5 py-1.5">
                      <div className="text-[#a8a1b5]">Bônus de Ouro</div>
                      <div className="font-bold text-[#ffbe5d]">+{goldBonusPct}% GP</div>
                    </div>
                    <div className="bg-[#23202a] border border-[#3a3447] rounded px-2.5 py-1.5">
                      <div className="text-[#a8a1b5]">Chance de Drop</div>
                      <div className="font-bold text-[#24cc8f]">{dropChancePct}% (máx. 50%)</div>
                    </div>
                    <div className="bg-[#23202a] border border-[#3a3447] rounded px-2.5 py-1.5">
                      <div className="text-[#a8a1b5]">Poder de Skills</div>
                      <div className="font-bold text-sky-300">{skillPowerMult.toFixed(2)}x</div>
                    </div>
                    <div className="bg-[#23202a] border border-[#3a3447] rounded px-2.5 py-1.5">
                      <div className="text-[#a8a1b5]">Eficiência Arcana</div>
                      <div className="font-bold text-sky-300">-{mpDiscountPct}% Custo MP</div>
                    </div>
                  </div>
                </div>
              </div>

              {/* Métricas Gerais */}
              <div>
                <h3 className="text-xs font-condensed font-bold uppercase tracking-wider text-[#d6c7ff] mb-2">
                  Histórico de Batalha & Progresso
                </h3>
                <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
                  {[
                    { label: 'Registros', value: metrics.tasksCompleted },
                    { label: 'Bosses', value: metrics.bossesDefeated },
                    { label: 'Críticos', value: metrics.criticalHits },
                    { label: 'Ouro Total', value: metrics.totalGoldEarned },
                    { label: 'Armoires', value: metrics.armoireOpened },
                    { label: 'Mascotes', value: petsCount },
                    {
                      label: 'Cartas Únicas',
                      value: Object.values(metrics.universes?.ownedCards ?? {}).filter((c) => c > 0).length,
                    },
                    { label: 'Renascimentos', value: rebirths },
                  ].map((m) => (
                    <div
                      key={m.label}
                      className="bg-[#1a181d] border border-[#3a3447] rounded-md p-2.5 text-center"
                    >
                      <div className="text-base font-condensed font-bold text-white tabular-nums">
                        {m.value}
                      </div>
                      <div className="text-[11px] text-[#a8a1b5]">{m.label}</div>
                    </div>
                  ))}
                </div>
              </div>
            </>
          )}

          {tab === 'achievements' && (
            <div className="space-y-3">
              {/* Filtro por Categoria */}
              <div className="flex flex-wrap gap-1.5">
                <button
                  onClick={() => setAchFilter('all')}
                  className={`px-2.5 py-1 rounded text-[11px] font-condensed font-bold transition cursor-pointer ${
                    achFilter === 'all'
                      ? 'bg-[#6133b4] text-white'
                      : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white border border-[#3a3447]'
                  }`}
                >
                  Todas ({ACHIEVEMENTS.length})
                </button>
                {ACHIEVEMENT_CATEGORIES.map((cat) => (
                  <button
                    key={cat.id}
                    onClick={() => setAchFilter(cat.id)}
                    className={`px-2.5 py-1 rounded text-[11px] font-condensed font-bold transition cursor-pointer ${
                      achFilter === cat.id
                        ? 'bg-[#6133b4] text-white'
                        : 'bg-[#1a181d] text-[#a8a1b5] hover:text-white border border-[#3a3447]'
                    }`}
                  >
                    {cat.label}
                  </button>
                ))}
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                {filteredAchievements.map((ach) => {
                  const unlocked = ach.check(ctx);
                  const cur = ach.getCurrent(ctx);
                  const pct = Math.max(0, Math.min(100, Math.round((cur / ach.target) * 100)));
                  return (
                    <div
                      key={ach.id}
                      className={`p-3 rounded-md border flex items-start gap-3 ${
                        unlocked
                          ? 'bg-[#2c2240] border-[#925cf3]'
                          : 'bg-[#1a181d] border-[#3a3447]'
                      }`}
                    >
                      <div
                        className={`w-10 h-10 rounded-md bg-[#23202a] border border-[#3a3447] flex items-center justify-center text-lg shrink-0 ${
                          unlocked ? '' : 'opacity-50 grayscale'
                        }`}
                      >
                        {ach.icon}
                      </div>
                      <div className="min-w-0 flex-1 space-y-1">
                        <div className="flex items-center justify-between gap-2">
                          <p className="text-xs sm:text-sm font-condensed font-bold text-white truncate">
                            {ach.title}
                          </p>
                          <span
                            className={`text-[10px] font-condensed font-bold tabular-nums shrink-0 ${
                              unlocked ? 'text-[#24cc8f]' : 'text-[#ffbe5d]'
                            }`}
                          >
                            {ach.formatProgress(ctx)}
                          </span>
                        </div>
                        <p className="text-[11px] text-[#a8a1b5]">{ach.description}</p>
                        <div className="w-full h-1.5 rounded-full bg-[#23202a] border border-[#3a3447] overflow-hidden">
                          <div
                            className={`h-full transition-all ${
                              unlocked ? 'bg-[#24cc8f]' : 'bg-[#6133b4]'
                            }`}
                            style={{ width: `${pct}%` }}
                          />
                        </div>
                      </div>
                    </div>
                  );
                })}
              </div>
            </div>
          )}

          {tab === 'backup' && (
            <div className="space-y-3">
              {redestinyScrollAvailable && onUseRedestinyScroll && (
                <div className="bg-[#1a181d] border border-[#ffbe5d]/60 rounded-md p-3.5 flex items-center justify-between gap-3">
                  <div>
                    <p className="text-xs sm:text-sm font-condensed font-bold text-[#ffbe5d]">
                      📜 Pergaminho de Redestino (1x Gratuito — v3.0.0)
                    </p>
                    <p className="text-xs text-[#cfc8dc]">
                      Reembolsa todos os pontos de atributos, limpa a classe atual (volta para Aprendiz) e cancela qualquer Provação ativa —{' '}
                      <strong className="text-white">preservando Nível, XP, Ouro, Inventário, Cartas e Mascotes</strong>.
                    </p>
                  </div>
                  {confirmRedestiny ? (
                    <div className="flex items-center gap-1.5 shrink-0">
                      <button
                        onClick={() => {
                          onUseRedestinyScroll();
                          setConfirmRedestiny(false);
                        }}
                        className="px-3 py-2 rounded bg-[#ffbe5d] hover:brightness-110 text-[#1a181d] text-xs font-condensed font-bold uppercase"
                      >
                        Confirmar Redestino
                      </button>
                      <button
                        onClick={() => setConfirmRedestiny(false)}
                        className="px-2.5 py-2 rounded bg-[#23202a] border border-[#3a3447] text-[#a8a1b5] text-xs font-condensed font-bold"
                      >
                        Cancelar
                      </button>
                    </div>
                  ) : (
                    <button
                      onClick={() => setConfirmRedestiny(true)}
                      className="px-3 py-2 rounded bg-[#ffbe5d]/20 hover:bg-[#ffbe5d]/30 border border-[#ffbe5d]/50 text-[#ffbe5d] text-xs font-condensed font-bold uppercase shrink-0"
                    >
                      Usar Pergaminho
                    </button>
                  )}
                </div>
              )}

              <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3.5 flex items-center justify-between gap-3">
                <div>
                  <p className="text-xs sm:text-sm font-condensed font-bold text-white">
                    Orbe do Renascimento
                  </p>
                  <p className="text-xs text-[#a8a1b5]">
                    Reinicia para o Nível 1 (exige Nível {REBIRTH_MIN_LEVEL}+) mantendo equipamentos, cartas e mascotes.
                    {rebirths === 0
                      ? ' Concede +50 GP apenas no 1º renascimento (Catch-Up não é reativado).'
                      : ' Você já recebeu o bônus único de +50 GP.'}
                  </p>
                </div>
                {level < REBIRTH_MIN_LEVEL ? (
                  <span className="px-3 py-2 rounded bg-[#23202a] border border-[#3a3447] text-[#8a8299] text-xs font-condensed font-bold shrink-0">
                    Nv. {REBIRTH_MIN_LEVEL}+ necessário
                  </span>
                ) : confirmRebirth ? (
                  <div className="flex items-center gap-1.5 shrink-0">
                    <button
                      onClick={() => {
                        onRebirth();
                        setConfirmRebirth(false);
                      }}
                      className="px-3 py-2 rounded bg-[#ff6165] hover:brightness-110 text-white text-xs font-condensed font-bold uppercase"
                    >
                      Confirmar Reset
                    </button>
                    <button
                      onClick={() => setConfirmRebirth(false)}
                      className="px-2.5 py-2 rounded bg-[#23202a] border border-[#3a3447] text-[#a8a1b5] text-xs font-condensed font-bold"
                    >
                      Cancelar
                    </button>
                  </div>
                ) : (
                  <button
                    onClick={() => setConfirmRebirth(true)}
                    className="flex items-center gap-1.5 px-3 py-2 rounded bg-[#24cc8f]/20 hover:bg-[#24cc8f]/30 border border-[#24cc8f]/40 text-[#24cc8f] text-xs font-condensed font-bold uppercase shrink-0"
                  >
                    <RotateCcw className="w-3.5 h-3.5" />
                    Renascer
                  </button>
                )}
              </div>

              {onResetLocal && !isAuthenticated && (
                <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3.5 flex items-center justify-between gap-3">
                  <div>
                    <p className="text-xs sm:text-sm font-condensed font-bold text-white">
                      Zerar Progresso Local
                    </p>
                    <p className="text-xs text-[#a8a1b5]">
                      Limpa estudos, treinos, inventário e nível salvos neste navegador para iniciar do zero.
                    </p>
                  </div>
                  {confirmResetLocal ? (
                    <div className="flex items-center gap-1.5 shrink-0">
                      <button
                        onClick={() => {
                          onResetLocal();
                          setConfirmResetLocal(false);
                        }}
                        className="px-3 py-2 rounded bg-[#ff6165] hover:brightness-110 text-white text-xs font-condensed font-bold uppercase"
                      >
                        Confirmar
                      </button>
                      <button
                        onClick={() => setConfirmResetLocal(false)}
                        className="px-2.5 py-2 rounded bg-[#23202a] border border-[#3a3447] text-[#a8a1b5] text-xs font-condensed font-bold"
                      >
                        Cancelar
                      </button>
                    </div>
                  ) : (
                    <button
                      onClick={() => setConfirmResetLocal(true)}
                      className="px-3 py-2 rounded bg-[#ff6165]/15 hover:bg-[#ff6165]/25 border border-[#ff6165]/40 text-[#ff8b8e] text-xs font-condensed font-bold uppercase shrink-0"
                    >
                      Zerar Local
                    </button>
                  )}
                </div>
              )}

              <div className="bg-[#1a181d] border border-[#3a3447] rounded-md p-3.5 flex items-center justify-between gap-3">
                <div>
                  <p className="text-xs sm:text-sm font-condensed font-bold text-white">
                    Backup Local (.json)
                  </p>
                  <p className="text-xs text-[#a8a1b5]">
                    {isAuthenticated
                      ? 'Exporte seu histórico em .json para arquivo pessoal. Importação e reset local ficam bloqueados em contas online.'
                      : 'Exporte seu progresso completo ou restaure um arquivo salvo anteriormente.'}
                  </p>
                </div>
                <div className="flex items-center gap-2 shrink-0">
                  <button
                    onClick={onExportSave}
                    className="flex items-center gap-1 px-3 py-2 rounded bg-[#6133b4] hover:bg-[#7241cc] text-white text-xs font-condensed font-bold uppercase"
                  >
                    <Download className="w-3.5 h-3.5" />
                    Exportar
                  </button>
                  {!isAuthenticated && (
                    <>
                      <button
                        onClick={() => fileInputRef.current?.click()}
                        className="flex items-center gap-1 px-3 py-2 rounded bg-[#23202a] hover:bg-[#2c2836] border border-[#3a3447] text-slate-200 text-xs font-condensed font-bold uppercase"
                      >
                        <Upload className="w-3.5 h-3.5" />
                        Importar
                      </button>
                      <input
                        ref={fileInputRef}
                        type="file"
                        accept="application/json,.json"
                        onChange={handleFileChange}
                        className="hidden"
                      />
                    </>
                  )}
                </div>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
