'use client'

import { useEffect, useRef, useState } from 'react'
import { PITANJA_U_PARTIJI, izaberiPartiju, type PitanjeKviza } from '@/lib/kviz/izbor'
import { BROJ_PITANJA } from '@/lib/oblasti'
import { Poruka } from './Strana'
import { Prodavnice } from './Prodavnice'

const TINTA = '#14152B', TACNO = '#14613F', NETACNO = '#B93A1B'
/** Visine knjiga na polici napretka, da red ne bude ravan kao traka. */
const VISINE = [44, 56, 38, 50, 60, 42, 54, 46, 58, 48]

const ocena = (n: number) =>
  n === PITANJA_U_PARTIJI ? 'Sve tačno. Svaka čast!' : n >= 7 ? 'Odlično!' : n >= 4 ? 'Dobro je. Još jedna partija?' : 'Nije bio tvoj krug. Probaj opet.'

/**
 * Kratak kviz u pregledaču: 10 pitanja, bez prijave i bez upisa rezultata. Pitanja se učitavaju tek na „Počni”.
 *
 * @example <KvizNaSajtu />
 */
export function KvizNaSajtu() {
  const [partija, setPartija] = useState<PitanjeKviza[] | null>(null)
  const [ishodi, setIshodi] = useState<boolean[]>([])
  const [broj, setBroj] = useState(0)
  const [izabran, setIzabran] = useState<number | null>(null)
  const [stanje, setStanje] = useState<'mirno' | 'ucitava' | 'greska'>('mirno')
  const vidjena = useRef(new Set<string>())
  const naslov = useRef<HTMLHeadingElement>(null)

  // Čitač ekrana i tastatura nastavljaju od novog pitanja, ne od dugmeta koje je nestalo.
  useEffect(() => { if (partija) naslov.current?.focus({ preventScroll: true }) }, [partija, broj])

  async function pocni() {
    setStanje('ucitava')
    try {
      const sva = (await import('@/lib/kviz/pitanja.json')).default as unknown as PitanjeKviza[]
      setPartija(izaberiPartiju(sva, vidjena.current))
      setIshodi([]); setBroj(0); setIzabran(null); setStanje('mirno')
    } catch (e) {
      console.warn('kviz na sajtu:', e)
      setStanje('greska')
    }
  }

  function odgovori(i: number) {
    if (!partija || izabran !== null) return
    setIzabran(i)
    setIshodi(s => [...s, i === partija[broj][3]])
  }

  const pitanje = partija?.[broj]
  const tacnih = ishodi.filter(Boolean).length

  return (
    <section id="odigraj" className="scroll-mt-24 rounded-3xl px-5 sm:px-10 pt-8 sm:pt-10 pb-8 sm:pb-10" style={{ background: '#F4B90A', color: TINTA }} aria-label="Odigraj kviz">
      <div className="flex items-end gap-1.5 sm:gap-2" style={{ borderBottom: `8px solid ${TINTA}` }} role="img" aria-label={`Tačno ${tacnih}, odgovoreno ${ishodi.length} od ${PITANJA_U_PARTIJI}`}>
        {VISINE.map((visina, i) => (
          <span key={i} className="w-[18px] sm:w-[26px] rounded-t-[4px] transition-colors" style={{ height: visina, background: ishodi[i] === undefined ? (partija && i === broj ? '#FFFFFF' : 'rgba(20,21,43,0.18)') : ishodi[i] ? TACNO : NETACNO }} />
        ))}
      </div>

      {!partija && (
        <div className="pt-7">
          <h2 style={{ fontSize: 'clamp(34px, 5.4vw, 60px)', letterSpacing: '-0.04em' }}>Odigraj 10 pitanja</h2>
          <p className="mt-3 text-[18px] font-medium">Odmah i ovde. Bez prijave i bez skidanja aplikacije.</p>
          <button type="button" onClick={pocni} disabled={stanje === 'ucitava'} className="btn btn-lg mt-6" style={{ background: TINTA, color: '#FFFFFF' }}>{stanje === 'ucitava' ? 'Učitavam…' : 'Počni kviz'}</button>
        </div>
      )}

      {pitanje && (
        <div className="pt-6">
          <p className="text-[15px] font-bold">{broj + 1} od {PITANJA_U_PARTIJI}, {pitanje[0]}</p>
          <h2 ref={naslov} tabIndex={-1} className="mt-2 sm:min-h-[2.4em] max-w-4xl" style={{ outline: 'none', fontSize: 'clamp(24px, 3.4vw, 38px)', letterSpacing: '-0.025em', lineHeight: 1.15 }}>{pitanje[1]}</h2>
          <ul className="mt-6 grid sm:grid-cols-2 gap-3">
            {pitanje[2].map((o, i) => {
              const jeTacan = i === pitanje[3], otkriven = izabran !== null
              const boja = !otkriven ? { background: '#FFFFFF', color: TINTA } : jeTacan ? { background: TACNO, color: '#FFFFFF' } : i === izabran ? { background: NETACNO, color: '#FFFFFF' } : { background: 'rgba(255,255,255,0.45)', color: TINTA }
              return (
                <li key={o}>
                  <button type="button" onClick={() => odgovori(i)} aria-disabled={otkriven} className="w-full min-h-[60px] rounded-xl px-5 py-3 flex items-center justify-between gap-4 text-left text-[18px] font-bold transition-colors" style={{ ...boja, cursor: otkriven ? 'default' : 'pointer' }}>
                    {o}
                    {otkriven && (jeTacan || i === izabran) && (
                      <svg className="shrink-0" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="3.2" strokeLinecap="round" strokeLinejoin="round" role="img" aria-label={jeTacan ? 'Tačan odgovor' : 'Tvoj odgovor, netačno'}><path d={jeTacan ? 'M4 12.5l5.5 5.5L20 7' : 'M6 6l12 12M18 6L6 18'} /></svg>
                    )}
                  </button>
                </li>
              )
            })}
          </ul>
          <div className="mt-6 min-h-[54px] flex items-center justify-between gap-4">
            <p role="status" className="text-[18px] font-bold">{izabran === null ? '' : izabran === pitanje[3] ? 'Tačno!' : `Tačan odgovor: ${pitanje[2][pitanje[3]]}`}</p>
            {izabran !== null && <button type="button" onClick={() => { setIzabran(null); setBroj(b => b + 1) }} className="btn btn-lg shrink-0" style={{ background: TINTA, color: '#FFFFFF' }}>{broj + 1 === PITANJA_U_PARTIJI ? 'Rezultat' : 'Dalje'}</button>}
          </div>
        </div>
      )}

      {partija && !pitanje && (
        <div className="pt-7">
          <h2 ref={naslov} tabIndex={-1} style={{ outline: 'none', fontSize: 'clamp(48px, 8vw, 92px)', letterSpacing: '-0.05em', lineHeight: 0.95 }}>{tacnih} od {PITANJA_U_PARTIJI}</h2>
          <p className="mt-3 text-[20px] font-bold">{ocena(tacnih)}</p>
          <button type="button" onClick={pocni} disabled={stanje === 'ucitava'} className="btn btn-lg mt-6" style={{ background: TINTA, color: '#FFFFFF' }}>Igraj ponovo</button>
          <p className="mt-9 mb-4 text-[18px] font-medium">U aplikaciji je još preko {BROJ_PITANJA} pitanja, dueli i rang lista.</p>
          <Prodavnice crna />
        </div>
      )}

      {stanje === 'greska' && <div className="mt-5"><Poruka vrsta="lose">Pitanja nisu stigla. Proveri vezu i probaj ponovo.</Poruka></div>}
    </section>
  )
}
