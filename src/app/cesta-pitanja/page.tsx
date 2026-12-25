import type { Metadata } from 'next'
import { PodaciPitanja, SpisakPitanja } from '@/components/CestaPitanja'
import { Prodavnice } from '@/components/Prodavnice'
import { Strana } from '@/components/Strana'
import { GRUPE_PITANJA } from '@/lib/cesta-pitanja'

export const metadata: Metadata = {
  title: 'Pitanja i odgovori: kviz i pravila igara',
  description: 'Kako se igraju Mafija, jamb, kaladont i potapanje brodova, koliko pitanja ima kviz, da li treba nalog i šta radi bez interneta. Svi odgovori na jednom mestu.',
  alternates: { canonical: '/cesta-pitanja' },
}

export default function StranaCestaPitanja() {
  return (
    <Strana boja="vino" naslov="Pitanja i odgovori" uvod="Pravila igara, kviz, igranje sa društvom i nalog." sirina="max-w-6xl">
      <div className="lg:grid lg:grid-cols-[260px_1fr] lg:gap-16">
        <nav aria-label="Sadržaj" className="mb-12 lg:mb-0 lg:sticky lg:top-32 lg:self-start">
          <ul className="text-[17px]">
            {GRUPE_PITANJA.map(g => <li key={g.id}><a href={`#${g.id}`} className="block py-2 font-medium hover:underline underline-offset-4" style={{ color: 'var(--ink-2)' }}>{g.naslov}</a></li>)}
          </ul>
        </nav>
        <div className="max-w-3xl space-y-14">
          {GRUPE_PITANJA.map(g => (
            <section key={g.id} id={g.id} className="scroll-mt-32">
              <h2 className="mb-4" style={{ fontSize: 'clamp(28px, 4vw, 40px)' }}>{g.naslov}</h2>
              <SpisakPitanja pitanja={g.pitanja} />
            </section>
          ))}
          <Prodavnice crna />
        </div>
      </div>
      <PodaciPitanja pitanja={GRUPE_PITANJA.flatMap(g => g.pitanja)} />
    </Strana>
  )
}
