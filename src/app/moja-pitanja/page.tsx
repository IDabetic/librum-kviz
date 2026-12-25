import Link from 'next/link'
import { redirect } from 'next/navigation'
import { BOJE, Poruka, Strana } from '@/components/Strana'
import { createClient } from '@/lib/supabase/server'
import { IconCheck } from '@/components/icons'
import { datum, oblik } from '@/lib/oblik'
import { segment } from '@/lib/segmenti'
import { ucitajPragBedza, jeAutorPitanja } from '@/lib/bedzevi'

// Pregled sopstvenih predloga. Čita se pod korisnikovom sesijom, kroz
// RLS politiku „users read own submissions” — nema šanse da se vidi tuđe
// pitanje ni kad bi se ruta pogodila sa strane.

export const dynamic = 'force-dynamic'

export const metadata = {
  title: 'Moja pitanja',
  description: 'Tvoja poslata pitanja za Librum igre i njihov status.',
  robots: { index: false, follow: false },
}

type Predlog = {
  id: string
  question_text: string
  correct_answer: string
  wrong_answers: string[] | null
  segment: string | null
  genre: string | null
  status: string
  reject_reason: string | null
  created_at: string
  reviewed_at: string | null
  accepted_id: string | null
  accepted_table: string | null
}

// Koliko je puta prihvaćeno pitanje odigrano i koliko tačno. Kafanski
// kviz nema te brojače u tabeli, pa se za njega ništa ne prikazuje.
type Ucinak = { prikazano: number; tacno: number | null }

const STATUSI: Record<string, { naziv: string; boja: string }> = {
  pending:  { naziv: 'Čeka proveru', boja: 'var(--warn-t)' },
  accepted: { naziv: 'Prihvaćeno',   boja: 'var(--ok-t)' },
  rejected: { naziv: 'Odbijeno',     boja: 'var(--bad-t)' },
}

export default async function MojaPitanjaPage() {
  const supabase = await createClient()
  const { data: { user } } = await supabase.auth.getUser()
  if (!user) redirect('/auth/prijava?redirect=/moja-pitanja')

  const prag = await ucitajPragBedza(supabase)
  const { data } = await supabase
    .from('question_submissions')
    .select('id, question_text, correct_answer, wrong_answers, segment, genre, status, reject_reason, created_at, reviewed_at, accepted_id, accepted_table')
    .eq('submitted_by', user.id)
    .order('created_at', { ascending: false })
    .limit(500)

  const redovi = (data ?? []) as Predlog[]

  // Učinak se čita po tabelama, jednim upitom po tabeli, i vezuje za
  // predlog preko `accepted_id`.
  const ucinak = new Map<string, Ucinak>()
  const poTabeli = new Map<string, string[]>()
  for (const r of redovi) {
    if (r.status !== 'accepted' || !r.accepted_id || !r.accepted_table) continue
    const lista = poTabeli.get(r.accepted_table) ?? []
    lista.push(r.accepted_id)
    poTabeli.set(r.accepted_table, lista)
  }
  for (const [tabela, ids] of poTabeli) {
    if (tabela === 'kafana_questions') continue
    const kolone = tabela === 'hangman_words'
      ? 'id, times_used, times_guessed'
      : 'id, times_shown, times_correct'
    const { data: statovi } = await supabase.from(tabela).select(kolone).in('id', ids)
    for (const red of (statovi ?? []) as unknown as Record<string, number | string>[]) {
      ucinak.set(String(red.id), tabela === 'hangman_words'
        ? { prikazano: Number(red.times_used ?? 0), tacno: Number(red.times_guessed ?? 0) }
        : { prikazano: Number(red.times_shown ?? 0), tacno: Number(red.times_correct ?? 0) })
    }
  }
  const broj = {
    pending: redovi.filter(r => r.status === 'pending').length,
    accepted: redovi.filter(r => r.status === 'accepted').length,
    rejected: redovi.filter(r => r.status === 'rejected').length,
  }

  const zbir = [['Čeka proveru', broj.pending, BOJE.zuta], ['Prihvaćeno', broj.accepted, BOJE.zelena], ['Odbijeno', broj.rejected, BOJE.crvena]] as const

  return (
    <Strana boja="zuta" naslov="Moja pitanja" korice={['pro', 'vesanje', 'book']} nazad={{ href: '/profil', ime: 'Profil' }}
      uvod={redovi.length === 0
        ? 'Još nema poslatih pitanja. Prvo ti otvara mesto među autorima.'
        : `Poslato: ${redovi.length} ${oblik(redovi.length, 'pitanje', 'pitanja', 'pitanja')}.`}
      dodatak={<Link href="/dodaj-pitanja" className="btn btn-lg" style={{ background: '#14152B', color: '#FFFFFF' }}>Dodaj pitanja</Link>}>
      {redovi.length > 0 && (
        <ul className="flex items-end gap-2 sm:gap-3" style={{ borderBottom: '10px solid var(--ink)' }}>
          {zbir.map(([naziv, n, boja], i) => (
            <li key={naziv} className="flex-1 min-w-0 rounded-t-xl p-3 sm:p-4 flex flex-col justify-between" style={{ ...boja, height: [120, 150, 104][i] }}>
              <span className="naslov text-[36px] leading-none tabular-nums">{n}</span>
              <span className="text-[14px] sm:text-[16px] font-bold leading-tight">{naziv}</span>
            </li>
          ))}
        </ul>
      )}

      {broj.accepted > 0 && (
        <p className="mt-6 text-[17px] font-semibold">
          {jeAutorPitanja(broj.accepted, prag) ? 'Oznaka „Autor pitanja” je tvoja.' : `Do oznake „Autor pitanja” ${oblik(prag - broj.accepted, 'fali', 'fale', 'fali')} još ${prag - broj.accepted}.`}{' '}
          <Link href="/autori-pitanja" className="underline underline-offset-4">Svi autori</Link>
        </p>
      )}

      <div className="mt-8">
        {redovi.map(r => {
          const st = STATUSI[r.status] ?? STATUSI.pending
          const u = r.accepted_id ? ucinak.get(r.accepted_id) : undefined
          const procenat = u && u.prikazano > 0 && u.tacno !== null ? Math.round((u.tacno / u.prikazano) * 100) : null
          return (
            <article key={r.id} className="py-6" style={{ borderTop: '1px solid var(--line)' }}>
              <p className="text-[14px]" style={{ color: 'var(--ink-2)' }}>
                <strong style={{ color: st.boja }}>{st.naziv}</strong>, {[segment(r.segment ?? 'pro').label, r.genre, datum(r.created_at)].filter(Boolean).join(', ')}
              </p>
              <h2 className="mt-2 text-[21px]" style={{ letterSpacing: '-0.02em', lineHeight: 1.2 }}>{r.question_text}</h2>
              <ul className="mt-3 text-[16px] space-y-1">
                <li className="flex items-start gap-2 font-semibold" style={{ color: 'var(--ok-t)' }}><IconCheck size={20} strokeWidth={2.6} className="shrink-0 mt-0.5" />{r.correct_answer}</li>
                {(r.wrong_answers ?? []).filter(Boolean).map(n => <li key={n} className="pl-7" style={{ color: 'var(--ink-2)' }}>{n}</li>)}
              </ul>
              {u && (
                <p className="mt-3 text-[15px] font-medium">
                  {u.prikazano === 0 ? 'Još nije došlo na red u igri.' : `U igri: ${u.prikazano} ${oblik(u.prikazano, 'put', 'puta', 'puta')}${procenat !== null ? `, tačno ${procenat}%` : ''}.`}
                </p>
              )}
              {r.status === 'rejected' && r.reject_reason && <div className="mt-3"><Poruka vrsta="lose">Razlog: {r.reject_reason}</Poruka></div>}
            </article>
          )
        })}
      </div>
    </Strana>
  )
}
