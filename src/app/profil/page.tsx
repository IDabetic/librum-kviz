import { createClient } from '@/lib/supabase/server'
import { Avatar } from '@/components/Avatar'
import { KarticaRekorda } from '@/components/KarticaRekorda'
import { Prodavnice } from '@/components/Prodavnice'
import { Poruka, Strana } from '@/components/Strana'
import Link from 'next/link'
import Image from 'next/image'
import { redirect } from 'next/navigation'
import { datum, oblik } from '@/lib/oblik'
import { jeAutorPitanja, ucitajPragBedza } from '@/lib/bedzevi'

function fmtTime(s: number): string {
  const m = Math.floor(s / 60)
  const sec = s % 60
  return `${String(m).padStart(2, '0')}:${String(sec).padStart(2, '0')}`
}

export default async function ProfilPage({
  searchParams,
}: {
  searchParams: Promise<{ suspendovan?: string }>
}) {
  const sp = await searchParams
  const supabase = await createClient()
  const { data: { user } } = await supabase.auth.getUser()
  if (!user) redirect('/auth/prijava')

  const { data: profile } = await supabase
    .from('profiles').select('*').eq('id', user.id).single()

  // Broj prihvaćenih pitanja nosi bedž „Autor pitanja”.
  const { data: doprinos } = await supabase
    .from('contributor_counts').select('accepted').eq('user_id', user.id).maybeSingle()
  const prihvacenih = doprinos?.accepted ?? 0
  const pragBedza = await ucitajPragBedza(supabase)

  // Pull stats for all games in parallel. Limits bumped from 20 → 5000
  // so play counts and avg-time stats are accurate (a user with 200
  // sessions used to show "20 igara" on their own profile).
  const [survivor, book, hangman, quick, duelGames] = await Promise.all([
    supabase.from('survivor_sessions')
      .select('score, questions_reached, correct_answers, wrong_answers, best_combo, total_time_seconds, created_at')
      .eq('user_id', user.id).order('created_at', { ascending: false }).limit(5000),
    supabase.from('book_sessions')
      .select('score, questions_reached, correct_answers, best_combo, accuracy, top_genre, top_genre_pct, total_time_seconds, created_at')
      .eq('user_id', user.id).order('created_at', { ascending: false }).limit(5000),
    supabase.from('hangman_sessions')
      .select('won, score, word, category, wrong_guesses, created_at')
      .eq('user_id', user.id).order('created_at', { ascending: false }).limit(5000),
    supabase.from('quick_sessions')
      .select('score, correct_count, wrong_count, accuracy, total_answered, duration_seconds, created_at')
      .eq('user_id', user.id).order('created_at', { ascending: false }).limit(5000),
    supabase.from('game_rooms')
      .select('host_id, guest_id, host_score, guest_score, host_finished, guest_finished, status, created_at')
      .or(`host_id.eq.${user.id},guest_id.eq.${user.id}`)
      .not('guest_id', 'is', null)
      .order('created_at', { ascending: false }).limit(2000),
  ])

  // Avg seconds per correct answer — flags suspect scores. Returns
  // null when there's nothing to divide so we skip rendering.
  function avgPerCorrect(rows: { total_time_seconds?: number | null; correct_answers?: number | null }[]): string | null {
    let totT = 0, totC = 0
    for (const r of rows) {
      totT += Number(r.total_time_seconds ?? 0)
      totC += Number(r.correct_answers ?? 0)
    }
    if (totC <= 0) return null
    return `${(totT / totC).toFixed(1).replace('.', ',')} s`
  }

  // Survivor stats
  const sSessions = survivor.data || []
  const sTotal = sSessions.length
  const sBest = sTotal ? Math.max(...sSessions.map(s => s.score)) : 0
  const sBestQ = sTotal ? Math.max(...sSessions.map(s => s.questions_reached)) : 0
  const sBestCombo = sTotal ? Math.max(...sSessions.map(s => s.best_combo)) : 0
  const sAvgT = avgPerCorrect(sSessions)

  // Book kviz stats
  const bSessions = book.data || []
  const bTotal = bSessions.length
  const bBest = bTotal ? Math.max(...bSessions.map(s => s.score)) : 0
  const bBestQ = bTotal ? Math.max(...bSessions.map(s => s.questions_reached)) : 0
  const bAvgT = avgPerCorrect(bSessions as { total_time_seconds?: number | null; correct_answers?: number | null }[])
  const bGenreTally: Record<string, number> = {}
  for (const r of bSessions) {
    if (r.top_genre) bGenreTally[r.top_genre] = (bGenreTally[r.top_genre] || 0) + 1
  }
  const bTopGenre = Object.entries(bGenreTally).sort((a, b) => b[1] - a[1])[0]?.[0] || null

  // Hangman stats
  const hSessions = hangman.data || []
  const hTotal = hSessions.length
  const hWins = hSessions.filter(s => s.won).length
  const hWinRate = hTotal ? Math.round((hWins / hTotal) * 100) : 0
  const hScore = hSessions.reduce((s, r) => s + (r.score ?? 0), 0)

  // Quick stats — schema differs (duration_seconds + correct_count)
  const qSessions = quick.data || []
  const qTotal = qSessions.length
  const qBest = qTotal ? Math.max(...qSessions.map(s => s.score)) : 0
  const qCorrect = qSessions.reduce((s, r) => s + (r.correct_count ?? 0), 0)
  const qAccuracy = qTotal ? Math.round((qSessions.reduce((s, r) => s + Number(r.accuracy), 0) / qTotal)) : 0
  const qAvgT: string | null = (() => {
    let totT = 0, totC = 0
    for (const r of qSessions) {
      totT += Number(r.duration_seconds ?? 0)
      totC += Number(r.correct_count ?? 0)
    }
    if (totC <= 0) return null
    return `${(totT / totC).toFixed(1).replace('.', ',')} s`
  })()

  // Duel stats
  const dGames = duelGames.data || []
  let dWins = 0, dLosses = 0, dDraws = 0
  dGames.forEach(g => {
    const isFinished = g.status === 'finished' || (g.host_finished && g.guest_finished)
    if (!isFinished) return
    const isHost = g.host_id === user.id
    const my = isHost ? (g.host_score ?? 0) : (g.guest_score ?? 0)
    const op = isHost ? (g.guest_score ?? 0) : (g.host_score ?? 0)
    if (my > op) dWins++
    else if (my < op) dLosses++
    else dDraws++
  })
  const dTotal = dWins + dLosses + dDraws

  const displayName = profile?.nickname || `${profile?.first_name || ''} ${profile?.last_name || ''}`.trim() || 'Igrač'
  const suspendovanDo = profile?.suspended_until && new Date(profile.suspended_until as string) > new Date() ? new Date(profile.suspended_until as string) : null
  const imaPartija = sTotal + bTotal + hTotal + qTotal + dTotal > 0
  const podaci = [profile?.nickname && `${profile.first_name ?? ''} ${profile.last_name ?? ''}`.trim(), profile?.city, profile?.email].filter(Boolean).join(', ')

  return (
    <Strana boja="zuta" korice={['osvajanje', 'pro']} sirina="max-w-6xl" uvod={<span className="break-words">{podaci}</span>}
      naslov={<span className="flex items-center gap-4 sm:gap-6"><Avatar avatar={profile?.avatar} ime={displayName} velicina={96} /><span className="min-w-0 break-words">{displayName}</span></span>}
      dodatak={(
        <div className="flex flex-wrap gap-3">
          <Link href="/moja-pitanja" className="btn btn-lg" style={{ background: '#14152B', color: '#FFFFFF' }}>Moja pitanja</Link>
          <Link href="/profil/podesavanja" className="btn btn-lg" style={{ background: '#FFFFFF', color: '#14152B' }}>Podešavanja</Link>
        </div>
      )}>
      {(sp.suspendovan === '1' || suspendovanDo) && (
        <div className="mb-10"><Poruka vrsta="lose">
          Nalog je suspendovan {suspendovanDo ? `do ${datum(suspendovanDo)}` : 'na 3 dana'}, jer su dva igrača prijavila tvoje pitanje kao netačno. Do tada nema igre ni slanja pitanja, a tvoja objavljena pitanja su povučena.
        </Poruka></div>
      )}
      {jeAutorPitanja(prihvacenih, pragBedza) && (
        <p className="mb-8 text-[17px] font-semibold"><Link href="/autori-pitanja" className="underline underline-offset-4">Autor pitanja</Link>, u igri {oblik(prihvacenih, 'je', 'su', 'je')} {prihvacenih} {oblik(prihvacenih, 'tvoje pitanje', 'tvoja pitanja', 'tvojih pitanja')}.</p>
      )}

      {!imaPartija ? (
        <div>
          <h2 className="text-[32px]">Još bez partije</h2>
          <p className="mt-3 mb-6 text-[17px]" style={{ color: 'var(--ink-2)' }}>Igre su u aplikaciji, a rezultati stižu ovde.</p>
          <Prodavnice />
        </div>
      ) : (
        <>
          <h2 className="mb-6 text-[32px]">Kvizovi</h2>
          <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-3 sm:gap-4">
            <KarticaRekorda korica="pro" boja="plava" label="PRO kviz" primary={{ value: sBest, label: 'Rekord' }}
              secondary={[{ value: sTotal, label: 'Partije' }, { value: sBestQ, label: 'Najviše pitanja' }, { value: sBestCombo, label: 'Najduži niz' }, ...(sAvgT ? [{ value: sAvgT, label: 'Po tačnom' }] : [])]} />
            <KarticaRekorda korica="book" boja="vino" label="Book kviz" primary={{ value: bBest, label: 'Rekord' }}
              secondary={[{ value: bTotal, label: 'Partije' }, { value: bBestQ, label: 'Najviše pitanja' }, ...(bTopGenre ? [{ value: bTopGenre, label: 'Najjači žanr' }] : []), ...(bAvgT ? [{ value: bAvgT, label: 'Po tačnom' }] : [])]} />
            <KarticaRekorda korica="duel" boja="crvena" label="Duel" primary={{ value: dWins, label: 'Pobede' }}
              secondary={[{ value: dTotal, label: 'Dueli' }, { value: dLosses, label: 'Porazi' }, { value: dDraws, label: 'Nerešeno' }]} />
            <KarticaRekorda korica="vesanje" boja="zelena" label="Vešanje" primary={{ value: hWins, label: 'Pobede' }}
              secondary={[{ value: hTotal, label: 'Partije' }, { value: `${hWinRate}%`, label: 'Uspeh' }, { value: hScore, label: 'Poeni' }]} />
            <KarticaRekorda korica="brzi" boja="ljubicasta" label="Brzi kviz" primary={{ value: qBest, label: 'Rekord' }}
              secondary={[{ value: qTotal, label: 'Runde' }, { value: qCorrect, label: 'Tačni' }, { value: `${qAccuracy}%`, label: 'Tačnost' }, ...(qAvgT ? [{ value: qAvgT, label: 'Po tačnom' }] : [])]} />
          </div>
        </>
      )}

      {(sTotal + bTotal + hTotal + qTotal) > 0 && (
        <section className="mt-14 max-w-3xl">
          <h2 className="mb-5 text-[32px]">Poslednje partije</h2>
          <ul>
            {recentMix(sSessions, bSessions, hSessions, qSessions).map((e, i) => (
              <li key={i} className="flex items-center gap-4 py-3.5" style={{ borderTop: '1px solid var(--line)' }}>
                <Image src={`/korice/${e.korica}.webp`} alt="" width={440} height={660} sizes="40px" className="w-9 h-auto shrink-0" />
                <span className="flex-1 min-w-0">
                  <span className="block text-[16px] font-bold">{e.title}</span>
                  <span className="block text-[14px]" style={{ color: 'var(--ink-2)' }}>{e.detail}, {datum(e.date)}</span>
                </span>
                <span className="naslov text-[22px] tabular-nums">{e.score}</span>
              </li>
            ))}
          </ul>
        </section>
      )}
    </Strana>
  )
}

// ── Poslednje partije iz svih igara ─────────────────────────────────────
type Activity = { korica: string; title: string; detail: string; score: number | string; date: Date }

function recentMix(survivor: SurvivorSession[], book: BookSession[], hangman: HangmanSession[], quick: QuickSession[]): Activity[] {
  const pitanja = (n: number) => `${n} ${oblik(n, 'pitanje', 'pitanja', 'pitanja')}`
  return [
    ...survivor.map(s => ({ korica: 'pro', title: 'PRO kviz', detail: `${pitanja(s.questions_reached)}, niz ${s.best_combo}, ${fmtTime(s.total_time_seconds)}`, score: s.score, date: new Date(s.created_at) })),
    ...book.map(b => ({ korica: 'book', title: 'Book kviz', detail: `${pitanja(b.questions_reached)}, ${b.top_genre ? `najjači žanr ${b.top_genre}` : fmtTime(b.total_time_seconds)}`, score: b.score, date: new Date(b.created_at) })),
    ...hangman.map(h => ({ korica: 'vesanje', title: 'Vešanje', detail: `${h.won ? 'pobeda' : 'poraz'}, ${h.wrong_guesses} ${oblik(h.wrong_guesses, 'greška', 'greške', 'grešaka')}`, score: h.won ? `+${h.score}` : h.score, date: new Date(h.created_at) })),
    ...quick.map(q => ({ korica: 'brzi', title: 'Brzi kviz', detail: `${q.correct_count} ${oblik(q.correct_count, 'tačan', 'tačna', 'tačnih')}, ${Math.round(Number(q.accuracy))}%`, score: q.score, date: new Date(q.created_at) })),
  ].sort((a, b) => b.date.getTime() - a.date.getTime()).slice(0, 12)
}

type SurvivorSession = { score: number; questions_reached: number; best_combo: number; total_time_seconds: number; created_at: string }
type BookSession = { score: number; questions_reached: number; top_genre: string | null; total_time_seconds: number; created_at: string }
type HangmanSession = { won: boolean; score: number; wrong_guesses: number; created_at: string }
type QuickSession = { score: number; correct_count: number; accuracy: number | string; created_at: string }
