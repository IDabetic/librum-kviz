import type { Metadata } from 'next'
import Link from 'next/link'
import { BROJ_STEPENICA, Postolje, RedoviListe, type Mesto } from '@/components/Postolje'
import { Poruka, Strana } from '@/components/Strana'
import { createClient } from '@/lib/supabase/server'

export const dynamic = 'force-dynamic'

export const metadata: Metadata = {
  title: 'Rang lista',
  description: 'Rang lista Librum igara uživo: Osvajač, Do krova!, Karijerista, Dnevni izazov, Složi policu, PRO kviz, Neboder i Od slova do biblioteke.',
  alternates: { canonical: '/ranglista' },
}

/** Igre i periodi kao u aplikaciji (RangListaView.swift); lista dolazi iz iste RPC rang_lista_igre. */
const IGRE = [
  ['osvajanje', 'Osvajač'], ['karijera', 'Karijerista'], ['skejter', 'Do krova!'], ['dnevni', 'Dnevni izazov'],
  ['polica', 'Složi policu'], ['pro', 'PRO kviz'], ['neboder', 'Neboder'], ['spajanje', 'Od slova do biblioteke'],
] as const
const PERIODI = [['dan', 'Dan'], ['nedelja', 'Nedelja'], ['mesec', 'Mesec'], ['godina', 'Godina']] as const
const BROJ_MESTA = 50
/** Dnevni izazov nema svoju koricu, dobija koricu PRO kviza. */
const KORICA: Record<string, string> = { karijera: 'karijerista', dnevni: 'pro' }

type Red = { mesto: number; user_id: string; nadimak: string | null; avatar: string | null; poeni: number; partija: number }

export default async function RangLista({ searchParams }: { searchParams: Promise<{ igra?: string; period?: string }> }) {
  const p = await searchParams
  // Nepoznata vrednost iz adrese pada na podrazumevanu, da upit ne ode sa proizvoljnim tekstom.
  const igra = IGRE.find(([k]) => k === p.igra)?.[0] ?? 'osvajanje'
  const period = PERIODI.find(([k]) => k === p.period)?.[0] ?? 'nedelja'
  const supabase = await createClient()
  const { data, error } = await supabase.rpc('rang_lista_igre', { p_igra: igra, p_period: period, p_broj: BROJ_MESTA })
  const redovi = (data ?? []) as Red[]
  const veza = (i: string, per: string) => `/ranglista?igra=${i}&period=${per}`

  const mesta: Mesto[] = redovi.map(r => ({ id: r.user_id, ime: r.nadimak || 'Igrač', avatar: r.avatar, broj: r.poeni, href: `/profil/${r.user_id}` }))
  const imaPostolje = mesta.length >= BROJ_STEPENICA
  const izbor = (naziv: string, stavke: readonly (readonly [string, string])[], izabrano: string, adresa: (k: string) => string, klasa: string) => (
    <nav className={`izbor overflow-x-auto whitespace-nowrap ${klasa}`} aria-label={naziv}>
      {stavke.map(([k, n]) => <Link key={k} href={adresa(k)} scroll={false} aria-current={k === izabrano ? 'page' : undefined} className={k === izabrano ? 'aktivan' : ''}>{n}</Link>)}
    </nav>
  )

  return (
    <Strana boja="crvena" naslov="Rang lista" uvod="Ista lista kao u aplikaciji, uživo." korice={[KORICA[igra] ?? igra]} sirina="max-w-5xl">
      {izbor('Igra', IGRE, igra, k => veza(k, period), 'text-[18px]')}
      {izbor('Period', PERIODI, period, k => veza(igra, k), 'mt-2 mb-10 text-[15px]')}
      {error ? <Poruka vrsta="lose">Rang lista se trenutno ne učitava. Osveži stranu za minut.</Poruka>
        : mesta.length === 0 ? <p className="text-[18px]" style={{ color: 'var(--ink-2)' }}>Još nema partija u ovom periodu. Prvi rezultat otvara listu.</p>
        : (
          <>
            {imaPostolje && <Postolje mesta={mesta.slice(0, BROJ_STEPENICA)} />}
            <div className={imaPostolje ? 'mt-6' : ''}><RedoviListe mesta={imaPostolje ? mesta.slice(BROJ_STEPENICA) : mesta} od={imaPostolje ? BROJ_STEPENICA + 1 : 1} /></div>
          </>
        )}
    </Strana>
  )
}
