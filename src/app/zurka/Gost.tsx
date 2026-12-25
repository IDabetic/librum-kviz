'use client'

import { vokativ } from '@/lib/vokativ'
import { useEffect, useMemo, useRef, useState } from 'react'
import { createClient } from '@/lib/supabase/client'
import { Prodavnice } from '@/components/Prodavnice'

/** Isto što i `Zurka.Javno` u aplikaciji (mobile/ios/LibrumKviz/Drustvo/Zurka/Zurka.swift). */
type Javno = {
  korak: 'pitanje' | 'odgovor' | 'kraj'
  faza: string
  pitanje: string
  opcije: string[]
  odgovorili: number[]
  dobitak: Record<string, number>
  poeni: Record<string, number>
  niz: Record<string, number>
}
type Soba = {
  id: string
  igra: string
  status: 'ceka' | 'igra' | 'kraj' | 'otkazano'
  verzija: number
  mesto: number
  stanje: { j?: Javno } | null
  igraci: { mesto: number; ime: string }[]
}

const BOJE = ['#F4B90A', '#F07A5A', '#7BD0A4', '#8FCBFF']
const SLOVA = 'ABCDEF'

/** Gost bez naloga ima svoj ključ u pregledaču, pa ga osvežena strana vraća na isto mesto. */
function kljucGosta(): string {
  try {
    const star = localStorage.getItem('librum-gost')
    if (star) return star
    const nov = crypto.randomUUID()
    localStorage.setItem('librum-gost', nov)
    return nov
  } catch {
    return crypto.randomUUID() // privatni režim bez skladišta: važi dok je strana otvorena
  }
}

function poruka(g: { message?: string } | null): string {
  const p = g?.message ?? ''
  if (p.includes('ne postoji')) return 'Nema sobe sa tim kodom. Proveri kod na velikom ekranu.'
  if (p.includes('puna')) return 'Soba je puna.'
  if (p.includes('već počela')) return 'Igra je već počela. Uđi kad krene sledeća.'
  return 'Ne ide baš sada. Probaj ponovo.'
}

/** Telefon gosta u Žurki: ime, pa dugmad za odgovor. Pitanje se vidi i na velikom ekranu. */
export default function Gost({ kod: pocetniKod = '' }: { kod?: string }) {
  const supabase = useMemo(() => createClient(), [])
  const gost = useRef('')
  const [kod, setKod] = useState(pocetniKod)
  const [ime, setIme] = useState('')
  const [soba, setSoba] = useState<Soba | null>(null)
  const [greska, setGreska] = useState('')
  const [radi, setRadi] = useState(false)
  const [bezVeze, setBezVeze] = useState(false)
  const [moj, setMoj] = useState<{ faza: string; broj: number } | null>(null)
  const verzija = useRef(-1)
  const id = soba?.id

  useEffect(() => {
    if (!id) return
    let gotovo = false
    let t: ReturnType<typeof setTimeout>
    async function osvezi() {
      const { data, error } = await supabase.rpc('drustvo_stanje', { p_id: id, p_gost: gost.current, p_verzija: verzija.current })
      if (gotovo) return
      if (error?.message.includes('nisi u ovoj sobi')) { setSoba(null); setGreska('Domaćin te je uklonio iz sobe.'); return }
      setBezVeze(!!error)
      if (data) {
        const s = data as Soba
        verzija.current = s.verzija
        // Nova runda opet kreće od faze „pitanje-0”, pa stari odgovor ne sme da je zaključa.
        if (s.stanje?.j && s.stanje.j.korak !== 'pitanje') setMoj(null)
        // Server šalje stanje samo kad se promenilo; inače ostaje prethodno.
        setSoba((pre) => ({ ...s, stanje: s.stanje ?? pre?.stanje ?? null }))
      }
      t = setTimeout(osvezi, 1000)
    }
    t = setTimeout(osvezi, 1000)
    return () => { gotovo = true; clearTimeout(t) }
  }, [id, supabase])

  async function udji(e: React.FormEvent) {
    e.preventDefault()
    setRadi(true); setGreska('')
    gost.current ||= kljucGosta()
    const { data, error } = await supabase.rpc('drustvo_udji', { p_kod: kod.trim().toUpperCase(), p_ime: ime.trim(), p_gost: gost.current })
    setRadi(false)
    if (error || !data) { setGreska(poruka(error)); return }
    verzija.current = (data as Soba).verzija
    setSoba(data as Soba)
  }

  const j = soba?.stanje?.j
  async function odgovori(broj: number) {
    if (!soba || !j) return
    setMoj({ faza: j.faza, broj })
    const { error } = await supabase.rpc('drustvo_potez', { p_id: soba.id, p_faza: j.faza, p_sadrzaj: { broj }, p_gost: gost.current })
    if (error) { setMoj(null); setBezVeze(true) }
  }

  if (!soba) {
    return (
      <Okvir>
        <form onSubmit={udji} className="m-auto w-full max-w-sm space-y-4">
          <h1 className="text-6xl font-extrabold tracking-tighter">Žurka</h1>
          {(!pocetniKod || greska) && (
            <input value={kod} onChange={(e) => setKod(e.target.value.toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 6))} required minLength={6} aria-label="Kod sobe" placeholder="Kod sobe"
              autoComplete="off" autoCapitalize="characters" className="h-16 w-full rounded-2xl bg-white px-5 text-2xl font-bold tracking-widest text-[#14152B] placeholder:tracking-normal placeholder:text-[#6B6E80]" />
          )}
          <input value={ime} onChange={(e) => setIme(e.target.value)} required maxLength={17} aria-label="Tvoje ime" placeholder="Tvoje ime" autoComplete="given-name"
            className="h-16 w-full rounded-2xl bg-white px-5 text-2xl font-bold text-[#14152B] placeholder:text-[#6B6E80]" />
          <button disabled={radi} className="h-16 w-full rounded-2xl bg-[#F4B90A] text-xl font-bold text-[#14152B] disabled:opacity-60">{radi ? 'Ulazim…' : 'Uđi'}</button>
          {greska && <p role="alert" className="text-lg font-semibold">{greska}</p>}
        </form>
      </Okvir>
    )
  }

  if (soba.igra !== 'zurka') {
    return <Okvir><div className="m-auto max-w-sm space-y-5 text-center"><h1 className="text-4xl font-extrabold tracking-tight">Za ovu igru treba aplikacija</h1><p className="text-lg">Skini Librum igre i upiši isti kod.</p><Prodavnice tamno /></div></Okvir>
  }

  const ja = String(soba.mesto)
  const poeni = j?.poeni ?? {}
  const mesto = Object.values(poeni).filter((p) => p > (poeni[ja] ?? 0)).length + 1
  const mojeIme = soba.igraci.find((i) => i.mesto === soba.mesto)?.ime ?? ''

  if (soba.status === 'otkazano') return <Okvir><Poruka naslov="Kraj" tekst="Domaćin je zatvorio sobu." /></Okvir>
  if (!j) return <Okvir bezVeze={bezVeze}><Poruka naslov={vokativ(mojeIme) ? `Unutra si, ${vokativ(mojeIme)}!` : 'Unutra si!'} tekst="Gledaj veliki ekran, domaćin pokreće igru." /></Okvir>

  if (j.korak === 'pitanje' && moj?.faza !== j.faza && !j.odgovorili.includes(soba.mesto)) {
    return (
      <Okvir bezVeze={bezVeze} poeni={poeni[ja] ?? 0}>
        <h1 className="py-3 text-center text-xl font-bold leading-snug">{j.pitanje}</h1>
        <div className="grid flex-1 gap-3 sm:grid-cols-2">
          {j.opcije.map((o, i) => (
            <button key={i} onClick={() => odgovori(i)} style={{ background: BOJE[i % 4] }} className="flex min-h-20 flex-col items-center justify-center rounded-3xl px-4 text-[#14152B] active:scale-[0.98]">
              <span className="text-3xl font-extrabold">{SLOVA[i]}</span>
              <span className="text-lg font-bold leading-tight">{o}</span>
            </button>
          ))}
        </div>
      </Okvir>
    )
  }

  const d = j.dobitak[ja] ?? 0
  const niz = j.niz[ja] ?? 0
  return (
    <Okvir bezVeze={bezVeze} poeni={poeni[ja] ?? 0}>
      {j.korak === 'pitanje' ? <Poruka naslov="Zapisano" tekst="Čekaju se ostali." />
        : j.korak === 'kraj' ? <Poruka naslov={`${mesto}. mesto`} tekst={`Osvojeno: ${(poeni[ja] ?? 0).toLocaleString('sr-Latn-RS')}`}><Prodavnice tamno /></Poruka>
          : <Poruka naslov={d > 0 ? `+${d}` : 'Nije to'} tekst={niz >= 3 ? `${niz} zaredom!` : `Trenutno ${mesto}. mesto`} />}
    </Okvir>
  )
}

function Poruka({ naslov, tekst, children }: { naslov: string; tekst: string; children?: React.ReactNode }) {
  return <div className="m-auto max-w-md space-y-4 text-center" aria-live="polite"><h1 className="text-6xl font-extrabold tracking-tighter [overflow-wrap:anywhere]">{naslov}</h1><p className="text-xl font-semibold">{tekst}</p>{children}</div>
}

/** Letnja noć sa sijalicama, kao u aplikaciji. */
function Okvir({ children, poeni, bezVeze }: { children: React.ReactNode; poeni?: number; bezVeze?: boolean }) {
  return (
    <main translate="no" className="relative flex min-h-dvh flex-col bg-[#2A1F5C] px-4 pb-6 pt-24 text-white">
      <svg aria-hidden viewBox="0 0 400 70" preserveAspectRatio="xMidYMin slice" className="pointer-events-none absolute inset-x-0 top-0 h-20 w-full">
        <path d="M-10 8 Q100 62 200 26 T410 14" fill="none" stroke="#15103A" strokeWidth="2.5" />
        {[[20, 24, 0], [75, 42, 1], [130, 43, 2], [185, 34, 3], [240, 18, 0], [295, 12, 1], [350, 17, 2]].map(([x, y, b]) => <g key={x} fill={BOJE[b]}><circle cx={x} cy={y + 8} r="14" opacity=".16" /><circle cx={x} cy={y + 8} r="6" /></g>)}
      </svg>
      {(poeni !== undefined || bezVeze) && <p className="absolute right-5 top-16 text-2xl font-extrabold tabular-nums">{bezVeze ? 'Tražim vezu…' : poeni!.toLocaleString('sr-Latn-RS')}</p>}
      {children}
    </main>
  )
}
