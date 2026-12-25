import Image from 'next/image'
import Link from 'next/link'
import { CestaPitanja, type PitanjeOdgovor } from '@/components/CestaPitanja'
import Footer from '@/components/Footer'
import Header from '@/components/Header'
import { Polica } from '@/components/Polica'
import { Prodavnice } from '@/components/Prodavnice'
import { Telefon } from '@/components/Telefon'
import { BROJ_PITANJA, OBLASTI } from '@/lib/oblasti'
import { POLICE } from '@/lib/polica'
import { createClient } from '@/lib/supabase/server'

const PITANJA: PitanjeOdgovor[] = [
  ['Šta su Librum igre?', 'Besplatna aplikacija sa preko 30 igara na srpskom: društvene igre, kvizovi, igre reči i mozgalice.'],
  ['Koliko pitanja ima kviz i iz kojih oblasti?', `Preko ${BROJ_PITANJA} pitanja na srpskom: ${OBLASTI.map(o => o.ime.toLowerCase().replace('tv', 'TV')).join(', ')}.`],
  ['Kako se igra sa društvom?', 'Jedan igrač napravi sobu i pokaže kod. Ostali ga skeniraju ili upišu u aplikaciji i svako igra na svom telefonu. Isto radi i kad niste na istom mestu. Za Zabranjene reči je dovoljan jedan telefon.'],
  ['Mogu li da igram bez društva?', 'Možeš. Do krova!, Neboder, Složi policu, kvizovi, zagonetke i mozgalice rade solo, a u većini društvenih igara prazna mesta popunjava računar.'],
  ['Kako se igra Osvajač?', 'Mapa ima 171 državu. Odgovaraš na pitanja, dobijaš vojske i napadaš susedne države, a svaka bitka je pitanje. Pobeđuje ko na kraju ima najviše poena.'],
  ['Da li je aplikacija besplatna?', 'Jeste, i sve igre u njoj. Nalog ti treba samo za sobe sa drugima i za rang liste.'],
]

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
            <h1 style={{ letterSpacing: '-0.05em', lineHeight: 0.95 }}>
              <span className="block mb-4 sm:mb-5" style={{ fontSize: 'clamp(25px, 4.4vw, 50px)', letterSpacing: '-0.035em', color: '#B93A1B' }}>Kviz sa preko {BROJ_PITANJA} pitanja</span>{' '}
              <span className="block" style={{ fontSize: 'clamp(46px, 9.4vw, 116px)' }}>Cela polica igara u telefonu</span>
            </h1>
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

        <section id="oblasti" className="scroll-mt-24 max-w-6xl mx-auto px-4 sm:px-6 pt-16 sm:pt-24" aria-labelledby="oblasti-naslov">
          <div className="sm:flex sm:items-baseline sm:justify-between sm:gap-10">
            <h2 id="oblasti-naslov" style={{ fontSize: 'clamp(30px, 4.4vw, 46px)' }}>Iz kojih oblasti su pitanja</h2>
            <Link href="/kviz#odigraj" className="mt-2 sm:mt-0 inline-block text-[16px] font-bold underline underline-offset-4">Odigraj kviz od 10 pitanja</Link>
          </div>
          <ul className="mt-7 grid grid-cols-2 lg:grid-cols-4 gap-x-6 sm:gap-x-10">
            {OBLASTI.map(o => (
              <li key={o.id} style={{ borderTop: '1px solid var(--line-jaka)' }}>
                <Link href={`/kviz#${o.id}`} className="block py-4 hover:text-[var(--brand)]">
                  <span className="naslov block text-[18px] sm:text-[21px] leading-tight">{o.ime}</span>
                  <span className="block mt-1 text-[14px] tabular-nums" style={{ color: 'var(--ink-2)' }}>preko {o.broj}</span>
                </Link>
              </li>
            ))}
          </ul>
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

        <CestaPitanja pitanja={PITANJA} />
      </main>
      <Footer />
    </div>
  )
}
