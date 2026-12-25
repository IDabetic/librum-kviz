import Image from 'next/image'
import Link from 'next/link'
import Footer from './Footer'
import Header from './Header'
import { IconBack } from './icons'

/** Boje igara iz aplikacije; tekst je izabran tako da kontrast bude bar AA. */
export const BOJE = {
  zuta: { background: '#F4B90A', color: '#14152B' },
  plava: { background: '#2349B8', color: '#FFFFFF' },
  crvena: { background: '#B93A1B', color: '#FFFFFF' },
  zelena: { background: '#14613F', color: '#FFFFFF' },
  vino: { background: '#7A2439', color: '#FFFFFF' },
  ljubicasta: { background: '#5A45C4', color: '#FFFFFF' },
  nebo: { background: '#8FCBFF', color: '#14152B' },
} as const
export type Boja = keyof typeof BOJE

/**
 * Okvir svake podstrane: naslov preko cele širine u boji, korice stoje na polici, a sadržaj počinje ispod daske.
 *
 * @example <Strana boja="plava" naslov="Autori pitanja" korice={['pro', 'book']}>…</Strana>
 */
export function Strana({ boja, naslov, uvod, korice = [], nazad, dodatak, sirina = 'max-w-3xl', children }: {
  boja: Boja; naslov: React.ReactNode; uvod?: React.ReactNode; korice?: string[]
  nazad?: { href: string; ime: string }; dodatak?: React.ReactNode; sirina?: string; children: React.ReactNode
}) {
  return (
    <div className="min-h-screen flex flex-col">
      <Header />
      <main className="flex-1 overflow-x-clip">
        <div style={{ ...BOJE[boja], borderBottom: '14px solid #14152B' }}>
          <div className="max-w-6xl mx-auto px-4 sm:px-6 flex items-end justify-between gap-10">
            <div className="min-w-0 flex-1 pt-8 pb-10 sm:pt-12 sm:pb-14">
              {nazad && (
                <Link href={nazad.href} className="inline-flex items-center gap-1 -ml-1 mb-5 min-h-11 text-[15px] font-bold"><IconBack size={20} strokeWidth={2.6} />{nazad.ime}</Link>
              )}
              <h1 className="break-words" style={{ fontSize: 'clamp(42px, 8vw, 92px)', letterSpacing: '-0.05em', lineHeight: 0.95 }}>{naslov}</h1>
              {uvod && <div className="mt-5 text-[17px] sm:text-[20px] font-medium leading-snug max-w-xl">{uvod}</div>}
              {dodatak && <div className="mt-7">{dodatak}</div>}
            </div>
            {korice.length > 0 && <KoriceNaPolici korice={korice} klase="hidden lg:flex shrink-0" />}
          </div>
        </div>
        <div className={`${sirina} mx-auto px-4 sm:px-6 pt-10 sm:pt-14`}>{children}</div>
      </main>
      <Footer />
    </div>
  )
}

/** Dve ili tri korice koje stoje jedna do druge, svaka malo drugačije visine. */
export function KoriceNaPolici({ korice, klase = '' }: { korice: string[]; klase?: string }) {
  const sirine = [150, 186, 132]
  return (
    <div className={`items-end gap-3 ${klase}`} aria-hidden>
      {korice.map((k, i) => <Image key={k} src={`/korice/${k}.webp`} alt="" width={440} height={660} sizes="190px" className="h-auto" style={{ width: sirine[i % sirine.length] }} />)}
    </div>
  )
}

/** Poruka u obrascu ili listi: uspeh, upozorenje ili greška. */
export function Poruka({ vrsta, children }: { vrsta: 'dobro' | 'pazi' | 'lose'; children: React.ReactNode }) {
  const b = { dobro: ['var(--ok-50)', 'var(--ok-t)'], pazi: ['var(--warn-50)', 'var(--warn-t)'], lose: ['var(--bad-50)', 'var(--bad-t)'] }[vrsta]
  return <div role={vrsta === 'lose' ? 'alert' : 'status'} className="rounded-xl px-4 py-3 text-[15px] font-medium" style={{ background: b[0], color: b[1] }}>{children}</div>
}
