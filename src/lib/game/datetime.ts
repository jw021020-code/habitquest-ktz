/**
 * Formata data e hora compactas em português brasileiro: `dd/mm · HH:mm` (ex.: `01/12 · 19:10`).
 * Retorna `fallback` caso `input` seja nulo ou inválido.
 */
export function formatShortDateTime(
  input: Date | number | string | null | undefined,
  fallback = ''
): string {
  if (input === null || input === undefined || input === '') return fallback;
  const dt = input instanceof Date ? input : new Date(input);
  if (Number.isNaN(dt.getTime())) return fallback;

  const datePart = dt.toLocaleDateString('pt-BR', {
    day: '2-digit',
    month: '2-digit',
  });
  const timePart = dt.toLocaleTimeString('pt-BR', {
    hour: '2-digit',
    minute: '2-digit',
  });
  return `${datePart} · ${timePart}`;
}

/**
 * Formata data e hora completas com ano (`dd/mm/aaaa HH:mm`) para tooltips.
 */
export function formatFullDateTime(
  input: Date | number | string | null | undefined
): string | undefined {
  if (input === null || input === undefined || input === '') return undefined;
  const dt = input instanceof Date ? input : new Date(input);
  if (Number.isNaN(dt.getTime())) return undefined;

  return dt.toLocaleString('pt-BR', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}
