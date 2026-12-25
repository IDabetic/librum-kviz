import Image from 'next/image'
import Link from 'next/link'
import Footer from '@/components/Footer'
import Header from '@/components/Header'
import { Polica } from '@/components/Polica'
import { Prodavnice } from '@/components/Prodavnice'
import { Telefon } from '@/components/Telefon'
import { POLICE } from '@/lib/polica'
import { createClient } from '@/lib/supabase/server'

const faqSchema = {
  '@context': 'https://schema.org',
  '@type': 'FAQPage',
  mainEntity: [
    ['Šta su Librum igre?', 'Besplatna aplikacija sa preko 30 igara na srpskom: društvene igre, kvizovi, igre reči i mozgalice.'],
    ['Kako se igra sa društvom?', 'Jedan igrač napravi sobu i pokaže kod. Ostali ga skeniraju ili upišu u aplikaciji i svako igra na svom telefonu. Isto radi i kad niste na istom mestu. Za Zabranjene reči je dovoljan jedan telefon.'],
    ['Mogu li da igram bez društva?', 'Možeš. Do krova!, Neboder, Složi policu, kvizovi, zagonetke i mozgalice rade solo, a u većini društvenih igara prazna mesta popunjava računar.'],
    ['Kako se igra Osvajač?', 'Mapa ima 171 državu. Odgovaraš na pitanja, dobijaš vojske i napadaš susedne države, a svaka bitka je pitanje. Pobeđuje ko na kraju ima najviše poena.'],
    ['Da li je aplikacija besplatna?', 'Jeste, i sve igre u njoj. Nalog ti treba samo za sobe sa drugima i za rang liste.'],
  ].map(([name, text]) => ({ '@type': 'Question', name, acceptedAnswer: { '@type': 'Answer', text } })),
}

type RedRanga = { mesto: number; user_id: string; nadimak: string | null; avatar: string | null; poeni: number; partija: number }

/** Izdvojene igre: boja je ista kao pozadina igre u aplikaciji, pa ekran prelazi u stranu. */
const IZDVOJENE = [
  { ekran: 'skejter', ime: 'Do krova!', boja: '#C8452F', tekst: '#FFFFFF', opis: 'Skejt, police i kombo koji raste dok te stubovi ne stignu. Skupi slova za LIBRUM i popni se od stare biblioteke do svemira.' },
  { ekran: 'mafija', ime: 'Mafija', boja: '#F4B90A', tekst: '#14152B', opis: 'Bez papirića i bez voditelja. Telefon svakome pokaže ulogu, noć prođe u tišini, a onda grad glasa. Od 4 do 12 igrača.' },
  { ekran: 'mozgalice', ime: 'Mozgalice', boja: '#8FCBFF', tekst: '#14152B', opis: 'Izvuci knjigu iz gužve, prođi lavirint u mraku, nacrtaj put do kutije. Četiri igre po sto nivoa, svaki teži od prethodnog.' },
]

const MESTA_NA_LISTI = 8
/** Drugo, prvo, treće: raspored i boje postolja kao u aplikaciji. */
const POSTOLJE = [{ i: 1, h: 170, b: '#2D5CC8', t: '#FFFFFF' }, { i: 0, h: 230, b: '#F4B90A', t: '#14152B' }, { i: 2, h: 135, b: '#7A2439', t: '#FFFFFF' }]

function Hrbat({ ime, boja, slova = '#FFFFFF', visina, sirina }: { ime: string; boja: string; slova?: string; visina: string; sirina: string }) {
  return <span aria-hidden className="hrbat hidden md:flex" style={{ background: boja, color: slova, height: visina, width: sirina, fontSize: 'clamp(15px, 1.5vw, 21px)' }}>{ime}</span>
}

export default async function Home() {
  const supabase = await createClient()
  const { data: rang } = await supabase.rpc('rang_lista_igre', { p_igra: 'osvajanje', p_period: 'nedelja', p_broj: MESTA_NA_LISTI })
  const lista = (rang ?? []) as RedRanga[]
  const korica = (id: string, sirina: string, klase = '') => (
    <span className={klase} style={{ width: sirina }}><Image src={`/korice/${id}.webp`} alt="" width={440} height={660} sizes="220px" priority /></span>
  )

  return (
    <div className="min-h-screen flex flex-col">
      <Header />
      <main className="flex-1 overflow-x-clip">
        <section className="pt-12 sm:pt-20 text-center">
          <div className="max-w-5xl mx-auto px-4 sm:px-6">
            <h1 style={{ fontSize: 'clamp(46px, 9.4vw, 116px)', letterSpacing: '-0.05em', lineHeight: 0.95 }}>Cela polica igara u telefonu</h1>
            <p className="mt-6 mx-auto text-[17px] sm:text-[20px] leading-snug max-w-2xl" style={{ color: 'var(--ink-2)' }}>
              Mafija, jamb, kviz, zagonetke i mozgalice. Preko 30 igara na srpskom, sa društvom ili solo.
            </p>
            <div className="mt-8 flex justify-center"><Prodavnice /></div>
          </div>
          <div className="izlog mt-12 sm:mt-14">
            {korica('mafija', 'clamp(90px, 12vw, 170px)', 'hidden sm:block')}
            <Hrbat ime="Jamb" boja="#14613F" visina="clamp(180px, 21vw, 300px)" sirina="clamp(38px, 4vw, 56px)" />
            <Hrbat ime="Osvajač" boja="#D2441F" visina="clamp(210px, 25vw, 350px)" sirina="clamp(42px, 4.4vw, 62px)" />
            {korica('karavan', 'clamp(92px, 13vw, 184px)')}
            <div className="mx-1 sm:mx-3 -mb-[90px] sm:-mb-[120px]" style={{ width: 'clamp(168px, 22vw, 290px)' }}>
              <Telefon src="/ekrani/pocetna.webp" alt="Početni ekran aplikacije Librum igre: polica sa igrama, dnevni izazov i igre reči" prioritet />
            </div>
            {korica('skejter', 'clamp(92px, 13vw, 184px)')}
            <Hrbat ime="Kaladont" boja="#F4B90A" slova="#14152B" visina="clamp(200px, 23vw, 326px)" sirina="clamp(40px, 4.2vw, 60px)" />
            <Hrbat ime="Mozgalice" boja="#5A45C4" visina="clamp(220px, 27vw, 372px)" sirina="clamp(42px, 4.4vw, 62px)" />
            {korica('zurka', 'clamp(90px, 12vw, 170px)', 'hidden sm:block')}
          </div>
        </section>

        <div id="igre" className="scroll-mt-24">{POLICE.slice(0, 2).map(p => <Polica key={p.id} polica={p} />)}</div>

        <section className="mt-20 sm:mt-28" aria-label="Izdvojene igre">
          {IZDVOJENE.map((g, i) => (
            <div key={g.ime} style={{ background: g.boja, color: g.tekst }}>
              <div className={`max-w-6xl mx-auto px-4 sm:px-6 flex flex-col md:flex-row items-center gap-8 md:gap-20 overflow-hidden ${i % 2 ? 'md:flex-row-reverse' : ''}`}>
                <div className="flex-1 pt-14 md:py-24">
                  <h2 style={{ fontSize: 'clamp(48px, 8vw, 104px)', letterSpacing: '-0.05em' }}>{g.ime}</h2>
                  <p className="mt-5 text-[18px] sm:text-[20px] leading-snug font-medium max-w-md">{g.opis}</p>
                </div>
                <div className="w-[250px] sm:w-[300px] shrink-0 -mb-32 md:mt-16"><Telefon src={`/ekrani/${g.ekran}.webp`} alt={`Ekran igre ${g.ime}`} /></div>
              </div>
            </div>
          ))}
        </section>

        {POLICE.slice(2).map(p => <Polica key={p.id} polica={p} />)}

        {lista.length >= POSTOLJE.length && (
          <section className="max-w-6xl mx-auto px-4 sm:px-6 pt-20 sm:pt-28 grid lg:grid-cols-2 gap-10 lg:gap-16 items-end">
            <div>
              <h2 style={{ fontSize: 'clamp(32px, 5vw, 56px)' }}>Osvajači ove nedelje</h2>
              <ol className="mt-10 flex items-end gap-3" style={{ borderBottom: '10px solid var(--ink)' }}>
                {POSTOLJE.map(({ i, h, b, t }) => (
                  <li key={i} className="flex-1 min-w-0 rounded-t-2xl p-4 flex flex-col justify-between" style={{ background: b, color: t, height: h }}>
                    <span className="naslov text-[40px] leading-none">{lista[i].mesto}</span>
                    <span><span className="block font-semibold truncate">{lista[i].nadimak || 'Igrač'}</span><span className="naslov block text-[20px] tabular-nums">{lista[i].poeni.toLocaleString('sr-RS')}</span></span>
                  </li>
                ))}
              </ol>
            </div>
            <div>
              <ol>
                {lista.slice(POSTOLJE.length).map(r => (
                  <li key={r.user_id} className="flex items-center gap-4 py-3.5" style={{ borderTop: '1px solid var(--line)' }}>
                    <span className="w-7 font-bold tabular-nums">{r.mesto}</span>
                    <span className="flex-1 font-medium truncate">{r.nadimak || 'Igrač'}</span>
                    <span className="naslov text-[20px] tabular-nums">{r.poeni.toLocaleString('sr-RS')}</span>
                  </li>
                ))}
              </ol>
              <Link href="/ranglista" className="btn btn-secondary btn-lg mt-6">Sve rang liste</Link>
            </div>
          </section>
        )}

        <section className="mt-20 sm:mt-28" style={{ background: '#F4B90A', color: '#14152B' }}>
          <div className="max-w-6xl mx-auto px-4 sm:px-6 py-16 sm:py-24">
            <h2 style={{ fontSize: 'clamp(42px, 8vw, 100px)', letterSpacing: '-0.05em' }}>Šta igramo?</h2>
            <div className="mt-8"><Prodavnice crna /></div>
          </div>
        </section>

        <section className="max-w-3xl mx-auto px-4 sm:px-6 pt-16 sm:pt-24">
          <h2 className="mb-6" style={{ fontSize: 'clamp(30px, 4vw, 44px)' }}>Česta pitanja</h2>
          {faqSchema.mainEntity.map(p => (
            <details key={p.name} className="pitanje" style={{ borderTop: '1px solid var(--line)' }}>
              <summary className="py-5 flex items-center justify-between gap-6 text-[18px] font-bold">{p.name}
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="3" strokeLinecap="round" aria-hidden><path d="M12 5v14M5 12h14" /></svg>
              </summary>
              <p className="pb-6 text-[16px] leading-relaxed" style={{ color: 'var(--ink-2)' }}>{p.acceptedAnswer.text}</p>
            </details>
          ))}
        </section>
      </main>
      <Footer />
      <script id="ld-faq" type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(faqSchema) }} />
    </div>
  )
}
