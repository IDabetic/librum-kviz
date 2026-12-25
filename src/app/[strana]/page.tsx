import type { Metadata } from 'next'
import Image from 'next/image'
import Link from 'next/link'
import { CestaPitanja, PlusZnak } from '@/components/CestaPitanja'
import { KvizNaSajtu } from '@/components/KvizNaSajtu'
import { Prodavnice } from '@/components/Prodavnice'
import { BOJE, Strana } from '@/components/Strana'
import { OBLASTI, STRUKE } from '@/lib/oblasti'
import { POLICE } from '@/lib/polica'
import { STRANE_IGARA } from '@/lib/strane-igara'

const SAJT = 'https://kviz.librum.club'

type Props = { params: Promise<{ strana: string }> }

// Samo poznate strane; sve ostalo je 404.
export const dynamicParams = false
export const generateStaticParams = () => STRANE_IGARA.map(s => ({ strana: s.slug }))

const nadji = async ({ params }: Props) => {
  const { strana } = await params
  return STRANE_IGARA.find(s => s.slug === strana)!
}

export async function generateMetadata(props: Props): Promise<Metadata> {
  const { title, description, slug } = await nadji(props)
  return { title, description, alternates: { canonical: `/${slug}` } }
}

export default async function StranaIgaraPage(props: Props) {
  const s = await nadji(props)
  const police = POLICE.filter(p => s.police.includes(p.id))
  const igre = police.flatMap(p => p.igre)
  const jeKviz = s.slug === 'kviz'
  const tamna = BOJE[s.boja].color === '#FFFFFF'
  const podaci = [
    { '@context': 'https://schema.org', '@type': 'BreadcrumbList', itemListElement: [
      { '@type': 'ListItem', position: 1, name: 'Librum igre', item: SAJT },
      { '@type': 'ListItem', position: 2, name: s.ime, item: `${SAJT}/${s.slug}` }] },
    { '@context': 'https://schema.org', '@type': 'ItemList', name: s.naslov, numberOfItems: igre.length,
      itemListElement: igre.map((i, n) => ({ '@type': 'ListItem', position: n + 1, item: { '@type': 'Game', name: i.ime, description: i.opis, inLanguage: 'sr-Latn', image: `${SAJT}/korice/${i.id}.webp` } })) },
  ]

  return (
    <Strana boja={s.boja} naslov={s.naslov} uvod={s.uvod} korice={s.korice} sirina="max-w-6xl" dodatak={<Prodavnice tamno={tamna} crna={!tamna} />}>
      {jeKviz && <div className="mb-14 sm:mb-20"><KvizNaSajtu /></div>}
      <div className="max-w-2xl space-y-4 text-[18px] leading-relaxed">{s.tekst.map(t => <p key={t}>{t}</p>)}</div>

      {police.map(p => (
        <section key={p.id} className="pt-14 sm:pt-20" aria-labelledby={`spisak-${p.id}`}>
          <h2 id={`spisak-${p.id}`} style={{ fontSize: 'clamp(28px, 4vw, 42px)' }}>{police.length > 1 ? p.naslov : 'Koje igre postoje'}</h2>
          <ul className="mt-7 grid sm:grid-cols-2 lg:grid-cols-3 gap-x-10 gap-y-8">
            {p.igre.map(i => (
              <li key={i.id} className="flex gap-4 items-start">
                <Image src={`/korice/${i.id}.webp`} alt="" width={440} height={660} sizes="84px" className="w-[84px] h-auto shrink-0" />
                <div>
                  <h3 className="text-[19px] leading-tight" style={{ letterSpacing: '-0.01em' }}>{i.ime}</h3>
                  <p className="mt-1 text-[14px] font-medium" style={{ color: 'var(--ink-2)' }}>{i.ljudi}</p>
                  <p className="mt-1.5 text-[16px] leading-snug">{i.opis}</p>
                </div>
              </li>
            ))}
          </ul>
        </section>
      ))}

      {jeKviz && (
        <section className="pt-16 sm:pt-24" aria-labelledby="oblasti">
          <h2 id="oblasti" style={{ fontSize: 'clamp(28px, 4vw, 42px)' }}>Pitanja i odgovori po oblastima</h2>
          <p className="mt-3 max-w-2xl text-[17px] leading-relaxed" style={{ color: 'var(--ink-2)' }}>Po tri prava pitanja iz svake oblasti. Dodirni pitanje da vidiš odgovor.</p>
          <div className="mt-10 grid md:grid-cols-2 gap-x-14 gap-y-12">
            {OBLASTI.map(o => (
              <section key={o.id} id={o.id} className="scroll-mt-28">
                <h3 className="text-[26px]">{o.ime}</h3>
                <p className="mt-1 mb-3 text-[16px]" style={{ color: 'var(--ink-2)' }}>{o.opis} Preko {o.broj} pitanja.</p>
                {o.primeri.map(([pitanje, odgovor]) => (
                  <details key={pitanje} className="pitanje" style={{ borderTop: '1px solid var(--line)' }}>
                    <summary className="py-3.5 flex items-center justify-between gap-5 text-[16px] font-medium leading-snug cursor-pointer">{pitanje}<PlusZnak velicina={16} /></summary>
                    <p className="pb-4 text-[17px] font-bold" style={{ color: 'var(--ok-t)' }}>{odgovor}</p>
                  </details>
                ))}
              </section>
            ))}
          </div>
          <p className="mt-12 max-w-3xl text-[17px] leading-relaxed">Karijerista ima i posebna pitanja za 20 struka: {STRUKE}.</p>
        </section>
      )}

      <CestaPitanja pitanja={s.faq} />

      <nav className="pt-14 text-center text-[18px] font-bold flex flex-wrap justify-center gap-x-8 gap-y-4" aria-label="Još igara">
        {STRANE_IGARA.filter(x => x.slug !== s.slug).map(x => <Link key={x.slug} href={`/${x.slug}`} className="underline underline-offset-4">{x.ime}</Link>)}
      </nav>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(podaci) }} />
    </Strana>
  )
}
