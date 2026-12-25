import type { Metadata } from 'next'
import Link from 'next/link'
import { notFound } from 'next/navigation'
import { Avatar } from '@/components/Avatar'
import { Strana } from '@/components/Strana'
import { createClient } from '@/lib/supabase/server'
import { oblik } from '@/lib/oblik'
import { KORICA_SEGMENTA, segment } from '@/lib/segmenti'
import { ucitajPragBedza, jeAutorPitanja } from '@/lib/bedzevi'

// Javna strana autora: šta je taj korisnik dao kvizu.
//
// Čita se iz pogleda `public_accepted_submissions`, koji namerno NEMA
// tačan odgovor ni netačne odgovore — strana sme da pokaže doprinos, ali
// ne sme da postane spisak rešenja.

export const dynamic = 'force-dynamic'

type Params = { params: Promise<{ id: string }> }

export async function generateMetadata({ params }: Params): Promise<Metadata> {
  const { id } = await params
  const supabase = await createClient()
  const { data } = await supabase
    .from('public_profiles').select('first_name, last_name, nickname').eq('id', id).single()
  const ime = data
    ? (data.nickname || `${data.first_name ?? ''} ${data.last_name ?? ''}`.trim() || 'Autor')
    : 'Autor'
  return {
    title: `${ime}, autor pitanja`,
    description: `Pitanja u Librum igrama čiji je autor ${ime}, sva prošla uredničku proveru.`,
    alternates: { canonical: `/autor/${id}` },
  }
}

type Pitanje = {
  id: string
  question_text: string
  segment: string | null
  genre: string | null
  reviewed_at: string | null
}

export default async function AutorPage({ params }: Params) {
  const { id } = await params
  const supabase = await createClient()

  const [{ data: profil }, { data: brojaci }, { data: pitanja }] = await Promise.all([
    supabase.from('public_profiles')
      .select('id, first_name, last_name, nickname, avatar, created_at').eq('id', id).single(),
    supabase.from('contributor_counts')
      .select('accepted, submissions, reports').eq('user_id', id).maybeSingle(),
    supabase.from('public_accepted_submissions')
      .select('id, question_text, segment, genre, reviewed_at')
      .eq('submitted_by', id)
      .order('reviewed_at', { ascending: false })
      .limit(200),
  ])

  if (!profil) notFound()

  const prag = await ucitajPragBedza(supabase)
  const ime = profil.nickname || `${profil.first_name ?? ''} ${profil.last_name ?? ''}`.trim() || 'Igrač'
  const lista = (pitanja ?? []) as Pitanje[]
  const prihvacenih = brojaci?.accepted ?? lista.length

  // Koliko je pitanja dao po segmentu — kratak pregled iznad spiska.
  const poSegmentu = new Map<string, number>()
  for (const p of lista) {
    const k = p.segment ?? 'pro'
    poSegmentu.set(k, (poSegmentu.get(k) ?? 0) + 1)
  }

  return (
    <Strana boja="plava" nazad={{ href: '/autori-pitanja', ime: 'Autori pitanja' }}
      naslov={<span className="flex items-center gap-4 sm:gap-6"><Avatar avatar={profil.avatar} ime={ime} velicina={88} /><span className="min-w-0 break-words">{ime}</span></span>}
      uvod={`${prihvacenih.toLocaleString('sr-RS')} ${oblik(prihvacenih, 'pitanje', 'pitanja', 'pitanja')} u igri.${jeAutorPitanja(prihvacenih, prag) ? ' Nosi oznaku „Autor pitanja”.' : ''}`}
      korice={[...poSegmentu.keys()].filter(k => KORICA_SEGMENTA[k]).slice(0, 3).map(k => KORICA_SEGMENTA[k])}
      dodatak={<Link href={`/profil/${id}`} className="btn btn-lg" style={{ background: '#FFFFFF', color: '#14152B' }}>Rezultati</Link>}>
      {lista.length === 0 ? (
        <p className="text-[17px]" style={{ color: 'var(--ink-2)' }}>Ovaj igrač još nema prihvaćeno pitanje.</p>
      ) : (
        <ul>
          {lista.map(p => (
            <li key={p.id} className="py-4" style={{ borderTop: '1px solid var(--line)' }}>
              <p className="text-[17px] font-bold leading-snug">{p.question_text}</p>
              <p className="mt-1 text-[14px]" style={{ color: 'var(--ink-2)' }}>{[segment(p.segment ?? 'pro').label, p.genre].filter(Boolean).join(', ')}</p>
            </li>
          ))}
        </ul>
      )}
      <p className="mt-8 text-[15px]" style={{ color: 'var(--ink-2)' }}>
        Odgovore čuvamo za igru. <Link href="/dodaj-pitanja" className="font-bold underline underline-offset-4" style={{ color: 'var(--ink)' }}>Pošalji i ti svoje pitanje</Link>
      </p>
    </Strana>
  )
}
