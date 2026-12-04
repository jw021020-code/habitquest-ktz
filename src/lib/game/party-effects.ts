import type { BossCombatModifiers, PlayerStats } from './formulas';

export type ParsedPartyEffect =
  | { kind: 'heal'; amount: number; skillName: string }
  | { kind: 'mana'; amount: number; skillName: string }
  | { kind: 'buff_con'; amount: number; skillName: string }
  | { kind: 'buff_str'; amount: number; skillName: string }
  | { kind: 'buff_per'; amount: number; skillName: string }
  | { kind: 'boss_vulnerable'; skillName: string }
  | { kind: 'boss_weaken'; skillName: string };

export interface PartyEffectMessage {
  id: string;
  user_id?: string | null;
  kind: 'chat' | 'system';
  content: string;
  created_at: string;
}

export interface ReconcilePartyEffectsInput {
  messages: PartyEffectMessage[];
  currentUserId: string | null;
  stats: PlayerStats;
  bossMods: BossCombatModifiers;
  lastAppliedAt?: string;
  appliedIds?: string[];
  nowMs?: number;
}

export interface ReconcilePartyEffectsResult {
  nextStats: PlayerStats;
  nextBossMods: BossCombatModifiers;
  nextLastAppliedAt: string;
  nextAppliedIds: string[];
  appliedCount: number;
  summaryLabels: string[];
  toastMessage: string | null;
}

export const PARTY_BUFF_CAP = 25;
export const MAX_PARTY_HEAL_AMOUNT = 150;
export const MAX_PARTY_MANA_AMOUNT = 24;
const OFFLINE_EFFECT_WINDOW_MS = 48 * 60 * 60 * 1000;
const MAX_STORED_EFFECT_IDS = 120;

export function parsePartySkillMessage(content: string): ParsedPartyEffect | null {
  if (!content.startsWith('🤝 ') && !content.startsWith('⚡ ') && !content.startsWith('💥 ')) return null;

  const healMatch = content.match(/\+(\d+) STA para toda a KTZ/);
  if (healMatch) {
    const amount = Math.min(MAX_PARTY_HEAL_AMOUNT, Math.max(1, Number(healMatch[1]) || 0));
    return { kind: 'heal', amount, skillName: 'Cura de Grupo' };
  }

  const manaMatch = content.match(/\+(\d+) MP para (?:toda a KTZ|os aliados)/);
  if (manaMatch) {
    const amount = Math.min(MAX_PARTY_MANA_AMOUNT, Math.max(1, Number(manaMatch[1]) || 0));
    return { kind: 'mana', amount, skillName: 'Onda Etérea' };
  }

  const paralyzeMatch = content.match(/Boss Paralisado.*\+\s*(\d+) MP/);
  if (paralyzeMatch) {
    const amount = Math.min(MAX_PARTY_MANA_AMOUNT, Math.max(1, Number(paralyzeMatch[1]) || 0));
    return { kind: 'mana', amount, skillName: 'Correntes de Trovão' };
  }

  const conMatch = content.match(/\+(\d+) CON para toda a KTZ/);
  if (conMatch) {
    const amount = Math.min(PARTY_BUFF_CAP, Math.max(1, Number(conMatch[1]) || 0));
    return { kind: 'buff_con', amount, skillName: 'Bastião da Guilda' };
  }

  const strMatch = content.match(/\+(\d+) STR para toda a KTZ/);
  if (strMatch) {
    const amount = Math.min(PARTY_BUFF_CAP, Math.max(1, Number(strMatch[1]) || 0));
    return { kind: 'buff_str', amount, skillName: 'Grito de Guerra' };
  }

  const perMatch = content.match(/\+(\d+) PER para toda a KTZ/);
  if (perMatch) {
    const amount = Math.min(PARTY_BUFF_CAP, Math.max(1, Number(perMatch[1]) || 0));
    return { kind: 'buff_per', amount, skillName: 'Marcar Presa' };
  }

  if (content.includes('Defesas do Boss quebradas')) {
    return { kind: 'boss_vulnerable', skillName: 'Quebra de Defesa' };
  }

  if (content.includes('Boss Vulnerável')) {
    return { kind: 'boss_vulnerable', skillName: 'Quebra-Guarda' };
  }

  if (content.includes('Boss Enfraquecido')) {
    return { kind: 'boss_weaken', skillName: 'Maldição da Fraqueza' };
  }

  return null;
}

function isBossResetMessage(msg: PartyEffectMessage): boolean {
  if (msg.kind !== 'system') return false;
  if (msg.content.includes('🏆') && (msg.content.includes('golpe final') || msg.content.includes('derrotou'))) {
    return true;
  }
  if (msg.content.includes('🧭') && msg.content.includes('alterou o Boss')) {
    return true;
  }
  return false;
}

/**
 * Reconcilia efeitos coletivos de skills aliados a partir de party_messages,
 * cobrindo tanto eventos Realtime quanto mensagens perdidas em modo offline/segundo plano.
 */
export function reconcilePartySkillMessages({
  messages,
  currentUserId,
  stats,
  bossMods,
  lastAppliedAt,
  appliedIds = [],
  nowMs = Date.now(),
}: ReconcilePartyEffectsInput): ReconcilePartyEffectsResult {
  const ordered = [...messages].sort(
    (a, b) => new Date(a.created_at).getTime() - new Date(b.created_at).getTime()
  );

  // Encontra o timestamp do último Boss derrotado/alterado para não vazar buffs/debuffs de Bosses anteriores
  let lastBossDefeatMs = -Infinity;
  for (const m of ordered) {
    if (isBossResetMessage(m)) {
      const ts = new Date(m.created_at).getTime();
      if (Number.isFinite(ts) && ts > lastBossDefeatMs) {
        lastBossDefeatMs = ts;
      }
    }
  }

  const knownIds = new Set(appliedIds);
  const nextAppliedIds = [...appliedIds];

  // Na 1ª inicialização pós-v1.2.2, não aplica curas/manas retroativas antigas,
  // mas restaura debuffs ativos no Boss atual.
  const isFirstInit = !lastAppliedAt;
  const parsedLastApplied = lastAppliedAt ? new Date(lastAppliedAt).getTime() : NaN;
  const lastAppliedMs = Number.isFinite(parsedLastApplied) ? parsedLastApplied : 0;

  const nextStats: PlayerStats = {
    ...stats,
    buffs: { ...(stats.buffs ?? { str: 0, int: 0, con: 0, per: 0 }) },
  };
  const nextBossMods: BossCombatModifiers = { ...bossMods };
  let appliedCount = 0;
  let maxSeenMs = lastAppliedMs;

  let totalHeal = 0;
  let totalMana = 0;
  let addedCon = 0;
  let addedStr = 0;
  let addedPer = 0;
  let addedVuln = false;
  let addedWeak = false;

  for (const m of ordered) {
    const msgMs = new Date(m.created_at).getTime();
    if (!Number.isFinite(msgMs)) continue;

    if (m.kind !== 'system') continue;
    const parsed = parsePartySkillMessage(m.content);
    if (!parsed) continue;

    // Restaura debuffs e buffs ativos do Boss atual (inclusive na 1ª inicialização ou após F5)
    const isBossDebuff = parsed.kind === 'boss_vulnerable' || parsed.kind === 'boss_weaken';
    if (isBossDebuff && msgMs > lastBossDefeatMs) {
      if (parsed.kind === 'boss_vulnerable' && !nextBossMods.vulnerable) {
        nextBossMods.vulnerable = true;
        if (!knownIds.has(m.id) && m.user_id !== currentUserId) {
          addedVuln = true;
          appliedCount += 1;
        }
      } else if (parsed.kind === 'boss_weaken' && !nextBossMods.weakened) {
        nextBossMods.weakened = true;
        if (!knownIds.has(m.id) && m.user_id !== currentUserId) {
          addedWeak = true;
          appliedCount += 1;
        }
      }
      if (!knownIds.has(m.id)) {
        knownIds.add(m.id);
        nextAppliedIds.push(m.id);
      }
      if (msgMs > maxSeenMs) maxSeenMs = msgMs;
      continue;
    }

    const isAttrBuff =
      parsed.kind === 'buff_con' || parsed.kind === 'buff_str' || parsed.kind === 'buff_per';

    if (isFirstInit) {
      // Na 1ª inicialização, buffs de atributo do Boss atual não são re-aplicados manualmente
      // se o banco já contém stats.buffs sincronizado, mas são marcados como vistos com watermark atualizado.
      if (!knownIds.has(m.id)) {
        knownIds.add(m.id);
        nextAppliedIds.push(m.id);
      }
      if (isAttrBuff && msgMs > lastBossDefeatMs && msgMs > maxSeenMs) {
        maxSeenMs = msgMs;
      }
      continue;
    }

    // Já aplicado anteriormente ou lançado pelo próprio jogador
    if (knownIds.has(m.id)) continue;
    if (!m.user_id || !currentUserId || m.user_id === currentUserId) {
      knownIds.add(m.id);
      nextAppliedIds.push(m.id);
      continue;
    }

    // Fora da janela segura de sincronização offline
    if (lastAppliedMs > 0 && msgMs <= lastAppliedMs) continue;
    if (nowMs - msgMs > OFFLINE_EFFECT_WINDOW_MS) continue;

    // Buffs de atributo só valem para o Boss atual (após a última derrota)
    if (isAttrBuff && msgMs <= lastBossDefeatMs) {
      knownIds.add(m.id);
      nextAppliedIds.push(m.id);
      continue;
    }

    switch (parsed.kind) {
      case 'heal': {
        const prevHp = nextStats.hp;
        nextStats.hp = Math.min(nextStats.max_hp, nextStats.hp + parsed.amount);
        totalHeal += Math.max(0, nextStats.hp - prevHp);
        break;
      }
      case 'mana': {
        const prevMp = nextStats.mp;
        nextStats.mp = Math.min(nextStats.max_mp, nextStats.mp + parsed.amount);
        totalMana += Math.max(0, nextStats.mp - prevMp);
        break;
      }
      case 'buff_con': {
        const nextVal = Math.min(PARTY_BUFF_CAP, nextStats.buffs.con + parsed.amount);
        addedCon += Math.max(0, nextVal - nextStats.buffs.con);
        nextStats.buffs.con = nextVal;
        break;
      }
      case 'buff_str': {
        const nextVal = Math.min(PARTY_BUFF_CAP, nextStats.buffs.str + parsed.amount);
        addedStr += Math.max(0, nextVal - nextStats.buffs.str);
        nextStats.buffs.str = nextVal;
        break;
      }
      case 'buff_per': {
        const nextVal = Math.min(PARTY_BUFF_CAP, nextStats.buffs.per + parsed.amount);
        addedPer += Math.max(0, nextVal - nextStats.buffs.per);
        nextStats.buffs.per = nextVal;
        break;
      }
    }

    knownIds.add(m.id);
    nextAppliedIds.push(m.id);
    appliedCount += 1;
    if (msgMs > maxSeenMs) maxSeenMs = msgMs;
  }

  const summaryLabels: string[] = [];
  if (totalMana > 0) summaryLabels.push(`+${totalMana} MP (Onda Etérea)`);
  if (totalHeal > 0) summaryLabels.push(`+${totalHeal} STA (Muralha da Guilda)`);
  if (addedCon > 0) summaryLabels.push(`+${addedCon} CON (Bastião)`);
  if (addedStr > 0) summaryLabels.push(`+${addedStr} STR (Grito de Guerra)`);
  if (addedPer > 0) summaryLabels.push(`+${addedPer} PER (Marcar Presa)`);
  if (addedVuln) summaryLabels.push('Boss Vulnerável (+20% Dano)');
  if (addedWeak) summaryLabels.push('Boss Enfraquecido (-25% Atq)');

  const toastMessage =
    summaryLabels.length > 0 ? `🤝 Apoio da KTZ recebido: ${summaryLabels.join(' · ')}!` : null;

  const latestServerMsgMs = ordered.reduce((acc, m) => {
    const ts = new Date(m.created_at).getTime();
    return Number.isFinite(ts) && ts > acc ? ts : acc;
  }, maxSeenMs);

  return {
    nextStats,
    nextBossMods,
    nextLastAppliedAt:
      latestServerMsgMs > 0 ? new Date(latestServerMsgMs).toISOString() : lastAppliedAt ?? new Date(nowMs).toISOString(),
    nextAppliedIds: nextAppliedIds.slice(-MAX_STORED_EFFECT_IDS),
    appliedCount,
    summaryLabels,
    toastMessage,
  };
}
