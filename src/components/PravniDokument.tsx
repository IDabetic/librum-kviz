import pravno from '@/lib/igre/pravno.json'
import { Strana, type Boja } from './Strana'

type Deo = { naslov: string; tekst: string[] }
type Dokument = { naslov: string; azurirano: string; delovi: Deo[] }

const BOJA = { privatnost: 'plava', uslovi: 'zelena', licence: 'vino' } as const satisfies Record<string, Boja>

/**
 * Pravni tekst sajta iz istog fajla koji čita aplikacija (src/lib/igre/pravno.json), da web i app nikad ne kažu različito.
 *
 * @example <PravniDokument vrsta="privatnost" />
 */
export default function PravniDokument({ vrsta }: { vrsta: 'privatnost' | 'uslovi' | 'licence' }) {
  const d = (pravno as Record<string, Dokument>)[vrsta]
  return (
    <Strana boja={BOJA[vrsta]} naslov={d.naslov} uvod={d.azurirano} sirina="max-w-6xl">
      <div className="lg:grid lg:grid-cols-[260px_1fr] lg:gap-16">
        <nav aria-label="Sadržaj" className="mb-10 lg:mb-0 lg:sticky lg:top-32 lg:self-start">
          <ol className="text-[15px]">
            {d.delovi.map((deo, i) => <li key={deo.naslov}><a href={`#deo-${i + 1}`} className="block py-1.5 font-medium hover:underline underline-offset-4" style={{ color: 'var(--ink-2)' }}>{i + 1}. {deo.naslov}</a></li>)}
          </ol>
        </nav>
        <article className="max-w-2xl text-[17px] leading-relaxed space-y-11">
          {d.delovi.map((deo, i) => (
            <section key={deo.naslov} id={`deo-${i + 1}`} className="scroll-mt-32 space-y-3">
              <h2 className="text-[26px]">{i + 1}. {deo.naslov}</h2>
              {deo.tekst.map(t => <p key={t}>{t}</p>)}
            </section>
          ))}
        </article>
      </div>
    </Strana>
  )
}
