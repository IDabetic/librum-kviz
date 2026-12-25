import Link from 'next/link'

export type PitanjeOdgovor = [pitanje: string, odgovor: string]

/** Plus koji se okrene u krstić kad se odgovor otvori (.pitanje u globals.css). */
export const PlusZnak = ({ velicina = 20 }: { velicina?: number }) => (
  <svg className="shrink-0" width={velicina} height={velicina} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="3" strokeLinecap="round" aria-hidden><path d="M12 5v14M5 12h14" /></svg>
)

/** Ista pitanja kao FAQPage podaci za pretraživače i AI pretragu. */
export function PodaciPitanja({ pitanja }: { pitanja: PitanjeOdgovor[] }) {
  const podaci = {
    '@context': 'https://schema.org', '@type': 'FAQPage',
    mainEntity: pitanja.map(([name, text]) => ({ '@type': 'Question', name, acceptedAnswer: { '@type': 'Answer', text } })),
  }
  return <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(podaci) }} />
}

/** Pitanja koja se otvaraju dodirom. */
export const SpisakPitanja = ({ pitanja }: { pitanja: PitanjeOdgovor[] }) => pitanja.map(([pitanje, odgovor]) => (
  <details key={pitanje} className="pitanje" style={{ borderTop: '1px solid var(--line)' }}>
    <summary className="py-5 flex items-center justify-between gap-6 text-[18px] font-bold cursor-pointer">{pitanje}<PlusZnak /></summary>
    <p className="pb-6 text-[17px] leading-relaxed" style={{ color: 'var(--ink-2)' }}>{odgovor}</p>
  </details>
))

/**
 * Česta pitanja: vidljiva lista i isti tekst kao FAQPage podaci za pretraživače.
 *
 * @example <CestaPitanja pitanja={[['Da li je besplatno?', 'Jeste.']]} />
 */
export function CestaPitanja({ pitanja }: { pitanja: PitanjeOdgovor[] }) {
  return (
    <section className="max-w-3xl mx-auto px-4 sm:px-6 pt-16 sm:pt-24" aria-labelledby="cesta-pitanja">
      <h2 id="cesta-pitanja" className="mb-6" style={{ fontSize: 'clamp(30px, 4vw, 44px)' }}>Česta pitanja</h2>
      <SpisakPitanja pitanja={pitanja} />
      <p className="pt-6 text-[17px] font-bold" style={{ borderTop: '1px solid var(--line)' }}><Link href="/cesta-pitanja" className="underline underline-offset-4">Sva pitanja i odgovori</Link></p>
      <PodaciPitanja pitanja={pitanja} />
    </section>
  )
}
