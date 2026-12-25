import Link from 'next/link'
import { Avatar } from './Avatar'

export type Mesto = { id: string; ime: string; avatar: string | null; broj: number; href?: string }

/** Drugo, prvo, treće: raspored i boje postolja kao u aplikaciji. */
const STEPENICE = [{ i: 1, h: 130, b: '#2D5CC8', t: '#FFFFFF' }, { i: 0, h: 185, b: '#F4B90A', t: '#14152B' }, { i: 2, h: 100, b: '#7A2439', t: '#FFFFFF' }]
export const BROJ_STEPENICA = STEPENICE.length

/**
 * Prva tri mesta kao knjige različite visine, sa likom na vrhu. Traži bar tri mesta.
 *
 * @example <Postolje mesta={mesta.slice(0, 3)} />
 */
export function Postolje({ mesta }: { mesta: Mesto[] }) {
  return (
    <ol className="flex items-end gap-2 sm:gap-3" style={{ borderBottom: '10px solid var(--ink)' }}>
      {STEPENICE.map(({ i, h, b, t }) => {
        const m = mesta[i]
        const sadrzaj = (
          <>
            <Avatar avatar={m.avatar} ime={m.ime} velicina={i === 0 ? 84 : 64} />
            <span className="mt-2.5 max-w-full px-1 font-bold text-[15px] truncate">{m.ime}</span>
            <span className="mt-2 w-full rounded-t-xl p-3 sm:p-4 flex flex-col justify-between text-left" style={{ background: b, color: t, height: h }}>
              <span className="naslov text-[34px] sm:text-[40px] leading-none">{i + 1}</span>
              <span className="naslov text-[18px] sm:text-[24px] tabular-nums">{m.broj.toLocaleString('sr-RS')}</span>
            </span>
          </>
        )
        const klase = 'flex flex-col items-center w-full min-w-0'
        return <li key={m.id} className="flex-1 min-w-0">{m.href ? <Link href={m.href} className={klase}>{sadrzaj}</Link> : <span className={klase}>{sadrzaj}</span>}</li>
      })}
    </ol>
  )
}

/** Ostatak liste ispod postolja: mesto, lik, ime i broj. */
export function RedoviListe({ mesta, od }: { mesta: Mesto[]; od: number }) {
  return (
    <ol start={od}>
      {mesta.map((m, i) => {
        const sadrzaj = (
          <>
            <span className="w-8 font-bold tabular-nums" style={{ color: 'var(--ink-2)' }}>{od + i}</span>
            <Avatar avatar={m.avatar} ime={m.ime} velicina={42} />
            <span className="flex-1 min-w-0 font-semibold text-[16px] truncate">{m.ime}</span>
            <span className="naslov text-[21px] tabular-nums">{m.broj.toLocaleString('sr-RS')}</span>
          </>
        )
        const klase = 'flex items-center gap-3 py-3'
        return <li key={m.id} style={{ borderTop: '1px solid var(--line)' }}>{m.href ? <Link href={m.href} className={klase}>{sadrzaj}</Link> : <span className={klase}>{sadrzaj}</span>}</li>
      })}
    </ol>
  )
}
