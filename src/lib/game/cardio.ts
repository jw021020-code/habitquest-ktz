export type CardioType = 'running' | 'walking' | 'cycling' | 'hiit';

export interface CardioOptionMeta {
  id: CardioType;
  label: string;
  icon: string;
  unit: 'km' | 'min';
  needsDuration: boolean;
  factor: number;
  maxRaw: number;
  placeholder: string;
  durationPlaceholder?: string;
  hint: string;
}

export const CARDIO_OPTIONS: CardioOptionMeta[] = [
  {
    id: 'running',
    label: 'Corrida / Caminhada',
    icon: '🏃',
    unit: 'km',
    needsDuration: true,
    factor: 1.0,
    maxRaw: 15,
    placeholder: 'Ex.: 3.0',
    durationPlaceholder: 'Ex.: 27',
    hint: 'Multiplicador contínuo pelo Pace (min/km): 12:00 = 0,50x · 9:00 = 0,75x · 6:00 = 1,05x · ≤4:00 = 1,35x',
  },
  {
    id: 'cycling',
    label: 'Bicicleta',
    icon: '🚴',
    unit: 'km',
    needsDuration: true,
    factor: 1 / 3,
    maxRaw: 45,
    placeholder: 'Ex.: 9.0',
    durationPlaceholder: 'Ex.: 30',
    hint: 'Proporcional à velocidade (km/h): ≤12 km/h = 0,22x · 18 km/h = 0,33x · 24 km/h = 0,42x · ≥30 km/h = 0,50x',
  },
  {
    id: 'hiit',
    label: 'HIIT / Funcional',
    icon: '🔥',
    unit: 'min',
    needsDuration: false,
    factor: 0.095,
    maxRaw: 60,
    placeholder: 'Ex.: 25',
    hint: 'Intensidade alta fixa: 25 min ≈ 2,4 km eq. · 60 min = 5,7 km eq. (máx. 60 min)',
  },
];

const CARDIO_MAP = new Map<CardioType, CardioOptionMeta>(
  CARDIO_OPTIONS.map((o) => [o.id, o])
);

export function getCardioOption(type?: CardioType): CardioOptionMeta {
  if (type === 'walking') return CARDIO_OPTIONS[0];
  return CARDIO_MAP.get(type ?? 'running') ?? CARDIO_OPTIONS[0];
}

function interpolatePiecewise(x: number, points: [number, number][]): number {
  if (x <= points[0][0]) return points[0][1];
  for (let i = 1; i < points.length; i++) {
    const [x1, y1] = points[i];
    if (x <= x1) {
      const [x0, y0] = points[i - 1];
      const t = (x - x0) / (x1 - x0);
      return y0 + t * (y1 - y0);
    }
  }
  return points[points.length - 1][1];
}

const PACE_POINTS: [number, number][] = [
  [4.0, 1.35],
  [5.0, 1.2],
  [6.0, 1.05],
  [7.5, 0.9],
  [9.0, 0.75],
  [12.0, 0.5],
  [15.0, 0.45],
];

const CYCLING_SPEED_POINTS: [number, number][] = [
  [12, 0.22],
  [18, 0.33],
  [24, 0.42],
  [30, 0.5],
];

export const MAX_DAILY_CARDIO_KM_EQ = 30;
export const MIN_MUSC_DURATION_MINUTES = 20;
export const MAX_MUSC_DURATION_MINUTES = 240;
export const MAX_DAILY_MUSC_WORKOUTS = 1;

export interface CardioValidationResult {
  valid: boolean;
  error?: string;
}

/**
 * Valida coerência física (pace/velocidade/duração) do cárdio para bloquear valores irreais.
 */
export function validateCardioInput(
  type: CardioType,
  kmOrMinutes: number,
  durationMinutes: number
): CardioValidationResult {
  if (!Number.isFinite(kmOrMinutes) || kmOrMinutes <= 0) {
    return { valid: false, error: 'Informe um valor positivo.' };
  }

  if (type === 'hiit') {
    if (!Number.isFinite(kmOrMinutes) || kmOrMinutes < 5) {
      return { valid: false, error: 'Duração mínima para HIIT / Funcional é de 5 minutos.' };
    }
    if (kmOrMinutes > 60) {
      return { valid: false, error: 'Duração máxima por registro de HIIT é de 60 minutos.' };
    }
    return { valid: true };
  }

  if (!Number.isFinite(durationMinutes) || durationMinutes <= 0) {
    return { valid: false, error: 'Informe a duração em minutos.' };
  }

  if (type === 'cycling') {
    if (kmOrMinutes < 0.5) {
      return { valid: false, error: 'Distância mínima para bicicleta é 0,5 km.' };
    }
    if (kmOrMinutes > 45) {
      return { valid: false, error: 'Distância máxima por registro de bicicleta é 45 km.' };
    }
    if (durationMinutes < 3 || durationMinutes > 360) {
      return { valid: false, error: 'Duração do pedal deve ficar entre 3 e 360 minutos.' };
    }
    const speedKmh = kmOrMinutes / (durationMinutes / 60);
    if (speedKmh > 55) {
      return {
        valid: false,
        error: `Velocidade irreal (${speedKmh.toFixed(1).replace('.', ',')} km/h > 55 km/h). Confira distância e tempo.`,
      };
    }
    if (speedKmh < 5) {
      return {
        valid: false,
        error: `Velocidade muito baixa (${speedKmh.toFixed(1).replace('.', ',')} km/h < 5 km/h). Confira os dados.`,
      };
    }
    return { valid: true };
  }

  // Corrida / Caminhada
  if (kmOrMinutes < 0.1) {
    return { valid: false, error: 'Distância mínima é 0,1 km.' };
  }
  if (kmOrMinutes > 15) {
    return { valid: false, error: 'Distância máxima por registro é 15 km.' };
  }
  if (durationMinutes < 2 || durationMinutes > 300) {
    return { valid: false, error: 'Duração deve ficar entre 2 e 300 minutos.' };
  }
  const pace = durationMinutes / kmOrMinutes;
  if (pace < 2.5) {
    return {
      valid: false,
      error: `Pace irreal (${formatPace(pace)} < 2:30 min/km). Confira distância e tempo.`,
    };
  }
  if (pace > 30) {
    return {
      valid: false,
      error: `Ritmo muito lento (${formatPace(pace)} > 30:00 min/km). Confira distância e tempo.`,
    };
  }
  return { valid: true };
}

export function getRunningPaceMultiplier(paceMinPerKm: number): number {
  return Math.round(interpolatePiecewise(paceMinPerKm, PACE_POINTS) * 1000) / 1000;
}

export function getCyclingSpeedMultiplier(speedKmh: number): number {
  return Math.round(interpolatePiecewise(speedKmh, CYCLING_SPEED_POINTS) * 1000) / 1000;
}

export function formatPace(paceMinPerKm: number): string {
  const totalSec = Math.max(1, Math.round(paceMinPerKm * 60));
  const mins = Math.floor(totalSec / 60);
  const secs = totalSec % 60;
  return `${mins}:${String(secs).padStart(2, '0')} min/km`;
}

export function getRunningIntensityLabel(paceMinPerKm: number): string {
  if (paceMinPerKm <= 4.25) return '⚡ Ritmo Elite';
  if (paceMinPerKm <= 5.5) return '🔥 Corrida Forte';
  if (paceMinPerKm <= 6.75) return '🏃 Corrida Padrão';
  if (paceMinPerKm <= 8.25) return '🏃 Trote Moderado';
  if (paceMinPerKm <= 10.5) return '🏃 Trote Leve';
  if (paceMinPerKm <= 13.5) return '🚶 Caminhada Rápida';
  return '🚶 Caminhada Leve';
}

export function getCyclingIntensityLabel(speedKmh: number): string {
  if (speedKmh >= 27) return '🔥 Pedal Intenso';
  if (speedKmh >= 21) return '🚴 Pedal Forte';
  if (speedKmh >= 15) return '🚴 Pedal Moderado';
  return '🚴 Passeio Leve';
}

export interface CardioLikeEntry {
  cardio?: boolean;
  cardioType?: CardioType;
  km?: number;
  durationMinutes?: number;
}

export interface CardioIntensityInfo {
  multiplier: number;
  kmEq: number;
  metricLabel: string;
  intensityLabel: string;
}

export function getCardioIntensityInfo(entry: CardioLikeEntry): CardioIntensityInfo {
  if (!entry.cardio) {
    return { multiplier: 0, kmEq: 0, metricLabel: '', intensityLabel: '' };
  }
  const type = entry.cardioType ?? 'running';

  if (type === 'hiit') {
    const mins = Math.min(60, Math.max(0, Number(entry.durationMinutes) || 0));
    const kmEq = Math.round(mins * 0.095 * 100) / 100;
    return {
      multiplier: 0.095,
      kmEq,
      metricLabel: `${mins} min`,
      intensityLabel: '🔥 Alta Intensidade',
    };
  }

  const km = Math.min(type === 'cycling' ? 45 : 15, Math.max(0, Number(entry.km) || 0));
  const mins = Math.max(0, Number(entry.durationMinutes) || 0);

  if (type === 'cycling') {
    if (km > 0 && mins > 0) {
      const speedKmh = km / (mins / 60);
      const mult = getCyclingSpeedMultiplier(speedKmh);
      return {
        multiplier: mult,
        kmEq: Math.round(km * mult * 100) / 100,
        metricLabel: `${speedKmh.toFixed(1).replace('.', ',')} km/h`,
        intensityLabel: getCyclingIntensityLabel(speedKmh),
      };
    }
    const mult = 1 / 3;
    return {
      multiplier: mult,
      kmEq: Math.round(km * mult * 100) / 100,
      metricLabel: '',
      intensityLabel: '🚴 Pedal Moderado',
    };
  }

  // Corrida / Caminhada (inclui legado 'walking')
  if (km > 0 && mins > 0) {
    const pace = mins / km;
    const mult = getRunningPaceMultiplier(pace);
    return {
      multiplier: mult,
      kmEq: Math.round(km * mult * 100) / 100,
      metricLabel: `Pace ${formatPace(pace)}`,
      intensityLabel: getRunningIntensityLabel(pace),
    };
  }

  const fallbackMult = type === 'walking' ? 0.5 : 1.0;
  return {
    multiplier: fallbackMult,
    kmEq: Math.round(km * fallbackMult * 100) / 100,
    metricLabel: '',
    intensityLabel: type === 'walking' ? '🚶 Caminhada' : '🏃 Corrida',
  };
}

/**
 * Converte qualquer modalidade de cárdio para KM Equivalente (km eq.),
 * usando Pace (Corrida/Caminhada), Velocidade Média (Bicicleta) ou Duração (HIIT),
 * mantendo compatibilidade retroativa com registros antigos sem tempo.
 */
export function getCardioEquivalentKm(entry: CardioLikeEntry): number {
  return getCardioIntensityInfo(entry).kmEq;
}

/**
 * Curva suave de retorno para XP/Gold/Dano de Cárdio (v3.1.0), sem teto duro de produção:
 * - 0 a 4 km eq. acumulados no dia: 100%
 * - 4 a 8 km eq. acumulados no dia: 60%
 * - Acima de 8 km eq. no dia: 30%
 */
export function computeEffectiveCardioKm(entryKmEq: number, todayKmEqBefore = 0): number {
  const start = Math.max(0, Number(todayKmEqBefore) || 0);
  const delta = Math.max(0, Number(entryKmEq) || 0);
  if (delta <= 0) return 0;
  const end = start + delta;
  const seg1 = Math.max(0, Math.min(end, 4) - Math.min(start, 4));
  const seg2 = Math.max(0, Math.min(end, 8) - Math.min(Math.max(start, 4), 8));
  const seg3 = Math.max(0, end - Math.max(start, 8));
  return Math.round((seg1 * 1.0 + seg2 * 0.6 + seg3 * 0.3) * 1000) / 1000;
}

export function formatCardioEntryBadge(entry: CardioLikeEntry): string {
  const info = getCardioIntensityInfo(entry);
  const type = entry.cardioType ?? 'running';

  if (type === 'hiit') {
    const mins = Math.max(0, Math.round(Number(entry.durationMinutes) || 0));
    return mins > 0
      ? `HIIT ${mins} min (${info.kmEq.toFixed(1).replace('.', ',')} km eq.)`
      : 'HIIT / Funcional';
  }

  const km = Math.max(0, Number(entry.km) || 0);
  const mins = Math.max(0, Math.round(Number(entry.durationMinutes) || 0));
  const baseLabel = type === 'cycling' ? 'Bicicleta' : type === 'walking' ? 'Caminhada' : 'Corrida';

  if (km <= 0) return baseLabel;
  if (mins > 0 && info.metricLabel) {
    return `${baseLabel} ${km} km · ${mins} min (${info.metricLabel} · ${info.kmEq.toFixed(1).replace('.', ',')} km eq.)`;
  }
  return `${baseLabel} ${km} km (${info.kmEq.toFixed(1).replace('.', ',')} km eq.)`;
}
