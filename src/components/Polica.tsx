import Image from 'next/image'
import type { PolicaIgara } from '@/lib/polica'

/**
 * Jedna polica: korice stoje na dasci, ispod je ime, broj igrača i kratak opis. Na telefonu se prevlači.
 *
 * @example <Polica polica={POLICE[0]} />
 */
export function Polica({ polica }: { polica: PolicaIgara }) {
  return (
    <section id={polica.id} className="scroll-mt-28 pt-16 sm:pt-24" aria-labelledby={`polica-${polica.id}`}>
      <div className="max-w-6xl mx-auto px-4 sm:px-6 sm:flex sm:items-baseline sm:justify-between sm:gap-10">
        <h2 id={`polica-${polica.id}`} style={{ fontSize: 'clamp(30px, 4.4vw, 46px)' }}>{polica.naslov}</h2>
        <p className="mt-2 sm:mt-0 text-[16px] leading-snug sm:text-right max-w-md" style={{ color: 'var(--ink-2)' }}>{polica.uvod}</p>
      </div>
      <div className="polica mt-7" tabIndex={0} role="group" aria-label={`Igre: ${polica.naslov}`}>
        <ul className="polica-red">
          {polica.igre.map(i => (
            <li key={i.id}>
              <span className="polica-knjiga"><Image src={`/korice/${i.id}.webp`} alt="" width={440} height={660} sizes="(min-width: 640px) 190px, 40vw" /></span>
              <span className="polica-daska" aria-hidden />
              <h3 className="mt-4 text-[17px] leading-tight" style={{ letterSpacing: '-0.01em' }}>{i.ime}</h3>
              <p className="mt-1 text-[13px] font-medium" style={{ color: 'var(--ink-2)' }}>{i.ljudi}</p>
              <p className="mt-1.5 text-[14px] leading-snug" style={{ color: 'var(--ink-2)' }}>{i.opis}</p>
            </li>
          ))}
        </ul>
      </div>
    </section>
  )
}
