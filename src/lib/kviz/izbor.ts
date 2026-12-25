export type PitanjeKviza = [oblast: string, pitanje: string, odgovori: string[], tacan: number]

/** Koliko pitanja ima jedna partija na sajtu. */
export const PITANJA_U_PARTIJI = 10

function promesaj<T>(niz: readonly T[], slucajno: () => number): T[] {
  const n = [...niz]
  for (let i = n.length - 1; i > 0; i--) { const j = Math.floor(slucajno() * (i + 1)); [n[i], n[j]] = [n[j], n[i]] }
  return n
}

/**
 * Bira partiju: svako pitanje iz druge oblasti dok ih ima, bez pitanja koja je igrač već video.
 * Kad neviđenih nema dovoljno, kreće ispočetka. Ponuđeni odgovori su promešani.
 *
 * @example izaberiPartiju(svaPitanja, new Set())
 */
export function izaberiPartiju(sva: readonly PitanjeKviza[], vidjena: Set<string>, slucajno: () => number = Math.random): PitanjeKviza[] {
  let nova = sva.filter(p => !vidjena.has(p[1]))
  if (nova.length < PITANJA_U_PARTIJI) { vidjena.clear(); nova = [...sva] }
  const oblasti = new Set<string>()
  const prva: PitanjeKviza[] = [], ostala: PitanjeKviza[] = []
  for (const p of promesaj(nova, slucajno)) (oblasti.has(p[0]) ? ostala : prva).push((oblasti.add(p[0]), p))
  return [...prva, ...ostala].slice(0, PITANJA_U_PARTIJI).map(([oblast, pitanje, odgovori, tacan]) => {
    vidjena.add(pitanje)
    const red = promesaj(odgovori.map((_, i) => i), slucajno)
    return [oblast, pitanje, red.map(i => odgovori[i]), red.indexOf(tacan)]
  })
}
