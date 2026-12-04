'use client';

import React, { useState } from 'react';
import { Award, CheckCircle2, Flame, Lock, Sparkles, Sword, X, XCircle } from 'lucide-react';
import {
  ClassDefinition,
  getEvolutionBranches,
  TIER2_UNLOCK_LEVEL,
} from '@/lib/game/classes';
import { PlayableHeroClass } from '@/lib/game/items';
import { CLASS_SKILLS } from '@/lib/game/skills';
import { HeroMetrics } from '@/lib/game/achievements';

interface ClassEvolutionModalProps {
  open: boolean;
  onClose: () => void;
  heroClass: PlayableHeroClass;
  level: number;
  activeTrial: HeroMetrics['activeClassTrial'];
  disabled?: boolean;
  onStartTrial: (targetClassId: PlayableHeroClass) => void;
  onCancelTrial: () => void;
  onCompleteTrial: () => void;
}

export function ClassEvolutionModal({
  open,
  onClose,
  heroClass,
  level,
  activeTrial,
  disabled = false,
  onStartTrial,
  onCancelTrial,
  onCompleteTrial,
}: ClassEvolutionModalProps) {
  const [confirmCancel, setConfirmCancel] = useState(false);

  if (!open) return null;

  const branches = getEvolutionBranches(heroClass);
  const activeBranch: ClassDefinition | undefined = activeTrial
    ? branches.find((b) => b.id === activeTrial.targetClassId)
    : undefined;

  const isTrialComplete = Boolean(
    activeBranch?.trial?.objectives.every(
      (obj) => (activeTrial?.progress?.[obj.id] ?? 0) >= obj.target
    )
  );

  return (
    <div className="fixed inset-0 z-50 bg-black/75 backdrop-blur-sm flex items-center justify-center p-4 select-none">
      <div className="bg-[#23202a] border border-[#6133b4] rounded-md w-full max-w-3xl max-h-[90vh] flex flex-col overflow-hidden shadow-2xl">
        <div className="bg-[#432874] px-4 py-3 flex items-center justify-between border-b border-[#36205d]">
          <div className="flex items-center gap-2">
            <Award className="w-4 h-4 text-[#ffbe5d]" />
            <h2 className="font-condensed font-bold text-base uppercase tracking-wide text-white">
              Evolução de Classe — Tier 2 (Nível {TIER2_UNLOCK_LEVEL}+)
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

        <div className="p-4 overflow-y-auto space-y-4">
          {level < TIER2_UNLOCK_LEVEL && (
            <div className="bg-[#1a181d] border border-[#ffbe5d]/40 rounded-md p-3 flex items-center gap-2.5 text-xs text-[#ffbe5d]">
              <Lock className="w-4 h-4 shrink-0" />
              <span>
                Alcance o <strong>Nível {TIER2_UNLOCK_LEVEL}</strong> para iniciar sua Provação da Classe. Você está no Nível {level}.
              </span>
            </div>
          )}

          {activeTrial && activeBranch && activeBranch.trial ? (
            <div className="bg-[#1a181d] border border-[#925cf3] rounded-md p-4 space-y-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div>
                  <span className="text-[11px] font-condensed font-bold uppercase tracking-wider text-[#d6c7ff]">
                    Provação em Andamento
                  </span>
                  <h3 className="text-lg font-condensed font-bold text-white flex items-center gap-2">
                    <Sparkles className="w-4 h-4 text-[#ffbe5d]" />
                    {activeBranch.label} · {activeBranch.trial.name}
                  </h3>
                  <p className="text-xs text-[#a8a1b5] mt-0.5">{activeBranch.trial.description}</p>
                </div>
                <span className={`px-2.5 py-1 rounded text-xs font-condensed font-bold border ${activeBranch.badgeClass}`}>
                  {activeBranch.primaryAttr} {activeBranch.isHybrid ? '· Híbrida' : '· Pura'}
                </span>
              </div>

              <div className="space-y-2.5">
                {activeBranch.trial.objectives.map((obj) => {
                  const current = Math.min(obj.target, activeTrial.progress?.[obj.id] ?? 0);
                  const pct = Math.min(100, Math.round((current / Math.max(1, obj.target)) * 100));
                  const done = current >= obj.target;
                  return (
                    <div key={obj.id} className="bg-[#23202a] border border-[#3a3447] rounded p-2.5">
                      <div className="flex items-center justify-between text-xs font-condensed font-bold mb-1">
                        <span className={done ? 'text-[#24cc8f] flex items-center gap-1' : 'text-[#cfc8dc]'}>
                          {done && <CheckCircle2 className="w-3.5 h-3.5" />}
                          {obj.label}
                        </span>
                        <span className="text-white tabular-nums">
                          {current} / {obj.target}
                          {obj.unit === 'minutes' ? ' min' : obj.unit === 'gold' ? ' GP' : ''}
                        </span>
                      </div>
                      <div className="w-full h-2 bg-[#1a181d] rounded-full overflow-hidden">
                        <div
                          className={`h-full transition-all ${done ? 'bg-[#24cc8f]' : 'bg-[#925cf3]'}`}
                          style={{ width: `${pct}%` }}
                        />
                      </div>
                    </div>
                  );
                })}
              </div>

              <div className="flex flex-wrap items-center justify-between gap-2 pt-2 border-t border-[#342e40]">
                {confirmCancel ? (
                  <div className="flex items-center gap-2">
                    <button
                      type="button"
                      disabled={disabled}
                      onClick={() => {
                        onCancelTrial();
                        setConfirmCancel(false);
                      }}
                      className="px-3 py-1.5 rounded bg-[#ff6165] hover:brightness-110 text-white text-xs font-condensed font-bold uppercase"
                    >
                      Confirmar Cancelamento
                    </button>
                    <button
                      type="button"
                      onClick={() => setConfirmCancel(false)}
                      className="px-2.5 py-1.5 rounded bg-[#23202a] border border-[#3a3447] text-[#a8a1b5] text-xs font-condensed font-bold"
                    >
                      Voltar
                    </button>
                  </div>
                ) : (
                  <button
                    type="button"
                    disabled={disabled}
                    onClick={() => setConfirmCancel(true)}
                    className="flex items-center gap-1.5 px-3 py-1.5 rounded bg-[#23202a] hover:bg-[#2c2836] border border-[#3a3447] text-[#ff8b8e] text-xs font-condensed font-bold uppercase"
                  >
                    <XCircle className="w-3.5 h-3.5" />
                    Cancelar Provação
                  </button>
                )}

                <button
                  type="button"
                  disabled={disabled || !isTrialComplete}
                  onClick={onCompleteTrial}
                  className={`flex items-center gap-1.5 px-4 py-2 rounded text-xs font-condensed font-bold uppercase tracking-wider transition ${
                    isTrialComplete && !disabled
                      ? 'bg-[#24cc8f] hover:brightness-110 text-[#1a181d] cursor-pointer'
                      : 'bg-[#23202a] text-[#6e677d] border border-[#3a3447] cursor-not-allowed'
                  }`}
                >
                  <Award className="w-4 h-4" />
                  Selar Evolução para {activeBranch.label}
                </button>
              </div>
            </div>
          ) : (
            <div className="grid grid-cols-1 gap-3">
              {branches.map((branch) => {
                const skills = CLASS_SKILLS[branch.id] ?? [];
                const canStart = level >= TIER2_UNLOCK_LEVEL && !disabled;
                return (
                  <div
                    key={branch.id}
                    className="bg-[#1a181d] border border-[#3a3447] hover:border-[#6133b4] rounded-md p-3.5 space-y-2.5 transition"
                  >
                    <div className="flex flex-wrap items-start justify-between gap-2">
                      <div>
                        <div className="flex flex-wrap items-center gap-2">
                          <span className={`px-2 py-0.5 rounded text-xs font-condensed font-bold border ${branch.badgeClass}`}>
                            {branch.label}
                          </span>
                          <span className="text-xs font-condensed font-bold text-[#d6c7ff]">
                            {branch.primaryAttr} · {branch.isHybrid ? 'Híbrida (Afinidade +50% / +30%)' : 'Pura (+50%)'}
                          </span>
                        </div>
                        <p className="text-xs text-[#a8a1b5] mt-1">{branch.subtitle}</p>
                      </div>

                      <button
                        type="button"
                        disabled={!canStart}
                        onClick={() => onStartTrial(branch.id)}
                        className={`px-3 py-1.5 rounded text-xs font-condensed font-bold uppercase tracking-wider flex items-center gap-1.5 transition ${
                          canStart
                            ? 'bg-[#6133b4] hover:bg-[#7241cc] text-white cursor-pointer'
                            : 'bg-[#23202a] text-[#6e677d] border border-[#3a3447] cursor-not-allowed'
                        }`}
                      >
                        <Flame className="w-3.5 h-3.5 text-[#ffbe5d]" />
                        Iniciar Provação
                      </button>
                    </div>

                    {branch.specPassiveName && (
                      <div className="bg-[#23202a] border border-[#342e40] rounded px-2.5 py-2 text-[11px]">
                        <span className="font-condensed font-bold text-[#ffbe5d] uppercase">
                          Passiva Tier 2 — {branch.specPassiveName}:{' '}
                        </span>
                        <span className="text-[#cfc8dc]">{branch.specPassiveDescription}</span>
                      </div>
                    )}

                    <div className="grid grid-cols-1 sm:grid-cols-2 gap-1.5">
                      {skills.map((s) => (
                        <div
                          key={s.id}
                          className="bg-[#23202a]/80 border border-[#2c2836] rounded px-2.5 py-1.5 text-[11px]"
                        >
                          <div className="font-condensed font-bold text-white flex items-center justify-between">
                            <span className="flex items-center gap-1">
                              <Sword className="w-3 h-3 text-[#925cf3]" />
                              {s.name}
                            </span>
                            <span className="text-[#50b5e9]">{s.mpCost} MP</span>
                          </div>
                          <p className="text-[#a8a1b5] text-[10px] leading-snug mt-0.5">{s.description}</p>
                        </div>
                      ))}
                    </div>

                    {branch.trial && (
                      <div className="pt-1 border-t border-[#2c2836] text-[11px] text-[#cfc8dc]">
                        <span className="font-condensed font-bold text-[#24cc8f] uppercase">
                          Provação ({branch.trial.name}):{' '}
                        </span>
                        {branch.trial.objectives.map((o) => `${o.label} (${o.target}${o.unit === 'minutes' ? 'm' : o.unit === 'gold' ? ' GP' : 'x'})`).join(' · ')}
                      </div>
                    )}
                  </div>
                );
              })}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
