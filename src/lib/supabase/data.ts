import { createClient } from './client';
import { Attributes, CharacterAppearance, EquippedGear, PlayableHeroClass } from '@/lib/game/items';
import { StatusEffect } from '@/lib/game/classes';
import { StableState } from '@/lib/game/pets';
import { HeroMetrics } from '@/lib/game/achievements';
import { StudyEntry } from '@/components/StudyLogCard';
import { WorkoutEntry } from '@/components/WorkoutLogCard';
import { CompensationPackage } from '@/components/CompensationModal';

export interface RemoteProfile {
  id: string;
  username: string;
  hero_class: PlayableHeroClass;
  level: number;
  hp: number;
  max_hp: number;
  mp: number;
  max_mp: number;
  xp: number;
  xp_to_next: number;
  gold: number;
  rebirths: number;
  allocated_stats: Attributes;
  buffs?: Attributes;
  appearance: CharacterAppearance;
  equipped: EquippedGear;
  costume: EquippedGear;
  use_costume: boolean;
  inventory: string[];
  stable: StableState;
  metrics: HeroMetrics;
  study_entries?: StudyEntry[];
  workout_entries?: WorkoutEntry[];
  party_id: string | null;
  created_at?: string;
}

export interface RemoteParty {
  id: string;
  name: string;
  invite_code: string;
  leader_id: string | null;
  boss_stage?: number;
  boss_instance_id?: string;
  last_transition_reason?: string;
  boss_id: string;
  boss_name: string;
  boss_sprite: string;
  boss_hp: number;
  boss_max_hp: number;
  boss_attack: number;
  reward_gold: number;
  reward_xp: number;
  boss_vulnerable?: boolean;
  boss_weakened?: boolean;
  physical_armor?: number;
  magic_resist?: number;
  status_effects?: StatusEffect[];
}

export interface RemotePartyMessage {
  id: string;
  party_id: string;
  user_id: string | null;
  username: string;
  kind: 'chat' | 'system';
  content: string;
  created_at: string;
}

export interface RemotePlayerGrant {
  user_id: string;
  nov2026_workout_grant: boolean;
  pending_compensation: CompensationPackage | null;
  redestiny_scroll_available?: boolean;
}

export interface RpcActionResponse<T = Record<string, unknown>> {
  ok: boolean;
  error?: string;
  outdated?: boolean;
  profile?: RemoteProfile;
  party?: RemoteParty | null;
  result?: T;
}

export async function fetchServerNowMs(): Promise<number | null> {
  try {
    const supabase = createClient();
    const { data, error } = await supabase.rpc('get_server_now');
    if (!error && typeof data === 'string') {
      const parsed = Date.parse(data);
      if (Number.isFinite(parsed)) return parsed;
    }
  } catch {
    // fallback para /api/time abaixo
  }

  try {
    const res = await fetch(`/api/time?t=${Date.now()}`, {
      cache: 'no-store',
      headers: { 'Cache-Control': 'no-cache' },
    });
    if (res.ok) {
      const json = (await res.json()) as { nowMs?: number };
      if (typeof json.nowMs === 'number' && Number.isFinite(json.nowMs)) {
        return json.nowMs;
      }
    }
  } catch {
    // fallback null
  }
  return null;
}

export async function fetchUserBundle(userId: string) {
  const supabase = createClient();

  const { data: profile, error: pErr } = await supabase
    .from('profiles')
    .select('*')
    .eq('id', userId)
    .maybeSingle<RemoteProfile>();

  if (pErr || !profile) return null;

  let party: RemoteParty | null = null;
  let members: RemoteProfile[] = [];
  let messages: RemotePartyMessage[] = [];
  let grant: RemotePlayerGrant | null = null;

  const { data: grantRow } = await supabase
    .from('player_grants')
    .select('user_id, nov2026_workout_grant, pending_compensation, redestiny_scroll_available')
    .eq('user_id', userId)
    .maybeSingle<RemotePlayerGrant>();
  grant = grantRow ?? null;

  if (profile.party_id) {
    const { data: partyData } = await supabase
      .from('parties')
      .select('*')
      .eq('id', profile.party_id)
      .maybeSingle<RemoteParty>();
    party = partyData ?? null;

    const { data: memberRows } = await supabase
      .from('profiles')
      .select('*')
      .eq('party_id', profile.party_id)
      .order('level', { ascending: false });
    members = (memberRows as RemoteProfile[]) ?? [];

    const { data: msgRows } = await supabase
      .from('party_messages')
      .select('*')
      .eq('party_id', profile.party_id)
      .order('created_at', { ascending: false })
      .limit(80);
    messages = (msgRows as RemotePartyMessage[]) ?? [];
  }

  return { profile, party, members, messages, grant };
}

export interface SupabaseWriteResult {
  ok: boolean;
  error?: string;
  outdated?: boolean;
}

/**
 * Atualiza APENAS campos visuais/cosméticos permitidos diretamente em profiles
 * (appearance, costume, use_costume). Toda progressão usa RPCs SECURITY DEFINER.
 */
export async function syncCosmeticsToSupabase(
  userId: string,
  patch: Pick<Partial<RemoteProfile>, 'appearance' | 'costume' | 'use_costume'>
): Promise<SupabaseWriteResult> {
  const supabase = createClient();
  const { error } = await supabase.from('profiles').update(patch).eq('id', userId);
  if (error) {
    console.error('[Supabase] Erro ao salvar cosméticos:', error.message);
    return {
      ok: false,
      error: error.message,
      outdated: error.message.includes('APP_OUTDATED'),
    };
  }
  return { ok: true };
}

export async function ensureKtzMembershipRpc(): Promise<RpcActionResponse> {
  return callGameRpc('ensure_ktz_membership');
}

export interface ClaimBossDefeatsResponse {
  ok: boolean;
  claimedCount: number;
  totalXp?: number;
  totalGold?: number;
  totalEggs?: number;
  totalPotions?: number;
  totalFragments?: number;
  totalBondXp?: number;
  gearLabels?: string[];
  bossName?: string;
  nextBossName?: string;
  leveledUp?: boolean;
  nextLevel?: number;
  profile?: RemoteProfile;
  party?: RemoteParty | null;
  error?: string;
}

export async function claimBossDefeatRewardsRpc(): Promise<ClaimBossDefeatsResponse> {
  try {
    const supabase = createClient();
    const { data, error } = await supabase.rpc('claim_boss_defeat_rewards');
    if (error) {
      return { ok: false, claimedCount: 0, error: error.message };
    }
    const payload = (data ?? {}) as Omit<ClaimBossDefeatsResponse, 'ok' | 'error'>;
    return {
      ok: true,
      ...payload,
      claimedCount: payload.claimedCount ?? 0,
    };
  } catch (err) {
    return {
      ok: false,
      claimedCount: 0,
      error: err instanceof Error ? err.message : 'Erro ao resgatar recompensas.',
    };
  }
}

export async function sendRemoteChatMessage(
  partyId: string,
  userId: string,
  username: string,
  content: string
): Promise<SupabaseWriteResult> {
  const supabase = createClient();
  const { error } = await supabase.from('party_messages').insert({
    party_id: partyId,
    user_id: userId,
    username,
    kind: 'chat',
    content,
  });
  if (error) {
    console.error('[Supabase] Erro ao enviar chat da guilda:', error.message);
    return {
      ok: false,
      error: error.message,
      outdated: error.message.includes('APP_OUTDATED'),
    };
  }
  return { ok: true };
}

export async function fetchLatestPartyBoss(partyId: string): Promise<RemoteParty | null> {
  const supabase = createClient();
  const { data } = await supabase
    .from('parties')
    .select('*')
    .eq('id', partyId)
    .maybeSingle<RemoteParty>();
  return data ?? null;
}

export async function fetchLatestPartyMessages(
  partyId: string,
  limit = 80
): Promise<RemotePartyMessage[]> {
  const supabase = createClient();
  const { data } = await supabase
    .from('party_messages')
    .select('*')
    .eq('party_id', partyId)
    .order('created_at', { ascending: false })
    .limit(limit);
  return (data as RemotePartyMessage[]) ?? [];
}

export async function callGameRpc<T = Record<string, unknown>>(
  fnName: string,
  params?: Record<string, unknown>
): Promise<RpcActionResponse<T>> {
  try {
    const supabase = createClient();
    const { data, error } = await supabase.rpc(fnName, params ?? {});
    if (error) {
      return {
        ok: false,
        error: error.message,
        outdated: error.message.includes('APP_OUTDATED'),
      };
    }
    const payload = (data ?? {}) as {
      profile?: RemoteProfile;
      party?: RemoteParty | null;
      result?: T;
    };
    return {
      ok: true,
      profile: payload.profile,
      party: payload.party,
      result: payload.result,
    };
  } catch (err) {
    return {
      ok: false,
      error: err instanceof Error ? err.message : 'Erro de comunicação com o servidor.',
    };
  }
}
