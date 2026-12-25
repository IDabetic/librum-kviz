/**
 * Srpski oblik reči uz broj: 1 pitanje, 3 pitanja, 5 pitanja, 21 pitanje, 12 pitanja.
 *
 * @example oblik(21, 'autor', 'autora', 'autora') // 'autor'
 */
export function oblik(n: number, jedan: string, dvaDoCetiri: string, pet: string): string {
  const poslednja = n % 10, dve = n % 100
  if (poslednja === 1 && dve !== 11) return jedan
  if (poslednja >= 2 && poslednja <= 4 && (dve < 12 || dve > 14)) return dvaDoCetiri
  return pet
}

const MESECI = ['januara', 'februara', 'marta', 'aprila', 'maja', 'juna', 'jula', 'avgusta', 'septembra', 'oktobra', 'novembra', 'decembra']

/**
 * Datum po našem vremenu, latinicom i u genitivu (Intl za sr-RS daje ćirilicu i nominativ).
 *
 * @example datum('2026-12-25T10:00:00Z') // '25. decembra'
 */
export function datum(kada: string | Date): string {
  const [, mesec, dan] = new Date(kada).toLocaleDateString('en-CA', { timeZone: 'Europe/Belgrade' }).split('-').map(Number)
  return `${dan}. ${MESECI[mesec - 1]}`
}
