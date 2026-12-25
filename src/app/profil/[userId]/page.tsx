import { createClient } from '@/lib/supabase/server'
import { Avatar } from '@/components/Avatar'
import { KarticaRekorda } from '@/components/KarticaRekorda'
import { Strana } from '@/components/Strana'
import { notFound } from 'next/navigation'

export default async function PublicProfilPage({ params }: { params: Promise<{ userId: string }> }) {
  const { userId } = await params
  const supabase = await createClient()

  // Public profile reads only the display-safe view. Email/role/phone
  // never leak through this page — those live behind RLS in `profiles`.
  const { data: profile } = await supabase
    .from('public_profiles')
    .select('id, first_name, last_name, nickname, avatar, city, created_at')
    .eq('id', userId).single()

  if (!profile) notFound()

  // Pull all session rows so play counts, max scores AND avg-time stats
  // are accurate. Bumped from 50 → 5000: a user with 200 sessions used
  // to show "50 igara" because the cap was the limit, not their actual
  // play count. Avg time per correct question = sum(total_time) / sum(correct).
  const [survivor, book, hangman, quick, duelGames] = await Promise.all([
    supabase.from('survivor_sessions')
      .select('score, questions_reached, best_combo, accuracy, correct_answers, total_time_seconds')
      .eq('user_id', userId).order('created_at', { ascending: false }).limit(5000),
    supabase.from('book_sessions')
      .select('score, questions_reached, top_genre, top_genre_pct, correct_answers, total_time_seconds')
      .eq('user_id', userId).order('created_at', { ascending: false }).limit(5000),
    supabase.from('hangman_sessions').select('won, score').eq('user_id', userId).limit(5000),
    supabase.from('quick_sessions')
      .select('score, correct_count, accuracy, total_answered, duration_seconds')
      .eq('user_id', userId).limit(5000),
    supabase.from('game_rooms')
      .select('host_id, guest_id, host_score, guest_score, host_finished, guest_finished, status')
      .or(`host_id.eq.${userId},guest_id.eq.${userId}`)
      .not('guest_id', 'is', null)
      .limit(2000),
  ])

  // ── Helper: average time per correct answer (seconds, 1 decimal) ─
  // Sum of total_time across all sessions divided by sum of correct
  // answers. Per-correct gives a fairness signal — a player with 2000
  // bodova in 1 game with avg 0.3s/correct is suspect. Returns null
  // when there's no data so we don't render "0.0s".
  function avgTimePerCorrect(rows: { total_time_seconds?: number | null; correct_answers?: number | null }[]): string | null {
    let totT = 0, totC = 0
    for (const r of rows) {
      totT += Number(r.total_time_seconds ?? 0)
      totC += Number(r.correct_answers ?? 0)
    }
    if (totC <= 0) return null
    return `${(totT / totC).toFixed(1).replace('.', ',')} s`
  }

  const sSessions = survivor.data || []
  const sBest = sSessions.length ? Math.max(...sSessions.map(s => s.score)) : 0
  const sBestQ = sSessions.length ? Math.max(...sSessions.map(s => s.questions_reached)) : 0
  const sAvgT = avgTimePerCorrect(sSessions)

  const bSessions = book.data || []
  const bBest = bSessions.length ? Math.max(...bSessions.map(s => s.score)) : 0
  const bAvgT = avgTimePerCorrect(bSessions)
  // Top genre across this user's book sessions: count appearances of top_genre, pick most frequent
  const genreTally: Record<string, number> = {}
  for (const r of bSessions) {
    if (r.top_genre) genreTally[r.top_genre] = (genreTally[r.top_genre] || 0) + 1
  }
  const bTopGenre = Object.entries(genreTally).sort((a, b) => b[1] - a[1])[0]?.[0] || null

  const hSessions = hangman.data || []
  const hWins = hSessions.filter(s => s.won).length
  const hWinRate = hSessions.length ? Math.round((hWins / hSessions.length) * 100) : 0

  const qSessions = quick.data || []
  const qBest = qSessions.length ? Math.max(...qSessions.map(s => s.score)) : 0
  // Brzi kviz tracks duration_seconds + correct_count (not the same
  // shape as the rest), so compute avg-per-correct inline.
  const qAvgT: string | null = (() => {
    let totT = 0, totC = 0
    for (const r of qSessions) {
      totT += Number(r.duration_seconds ?? 0)
      totC += Number(r.correct_count ?? 0)
    }
    if (totC <= 0) return null
    return `${(totT / totC).toFixed(1).replace('.', ',')} s`
  })()


  let dWins = 0, dLosses = 0, dDraws = 0, dPlays = 0
  ;(duelGames.data || []).forEach(g => {
    const isFinished = g.status === 'finished' || (g.host_finished && g.guest_finished)
    if (!isFinished) return
    dPlays++
    const isHost = g.host_id === userId
    const my = isHost ? (g.host_score ?? 0) : (g.guest_score ?? 0)
    const op = isHost ? (g.guest_score ?? 0) : (g.host_score ?? 0)
    if (my > op) dWins++
    else if (my < op) dLosses++
    else dDraws++
  })

  const displayName = profile.nickname || `${profile.first_name || ''} ${profile.last_name || ''}`.trim() || 'Igrač'
  const imaPartija = sSessions.length + bSessions.length + hSessions.length + qSessions.length + dPlays > 0
  const podaci = [profile.nickname && `${profile.first_name ?? ''} ${profile.last_name ?? ''}`.trim(), profile.city].filter(Boolean).join(', ')

  return (
    <Strana boja="nebo" nazad={{ href: '/ranglista', ime: 'Rang lista' }} korice={['osvajanje', 'pro']} sirina="max-w-6xl" uvod={podaci || undefined}
      naslov={<span className="flex items-center gap-4 sm:gap-6"><Avatar avatar={profile.avatar} ime={displayName} velicina={96} /><span className="min-w-0 break-words">{displayName}</span></span>}>
      {!imaPartija ? <p className="text-[18px]" style={{ color: 'var(--ink-2)' }}>Još bez partije u kvizovima.</p> : (
        <>
          <h2 className="mb-6 text-[32px]">Kvizovi</h2>
          <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-3 sm:gap-4">
            <KarticaRekorda korica="pro" boja="plava" label="PRO kviz" primary={{ value: sBest, label: 'Rekord' }}
              secondary={[{ value: sSessions.length, label: 'Partije' }, { value: sBestQ, label: 'Najviše pitanja' }, ...(sAvgT ? [{ value: sAvgT, label: 'Po tačnom' }] : [])]} />
            <KarticaRekorda korica="book" boja="vino" label="Book kviz" primary={{ value: bBest, label: 'Rekord' }}
              secondary={[{ value: bSessions.length, label: 'Partije' }, ...(bTopGenre ? [{ value: bTopGenre, label: 'Najjači žanr' }] : []), ...(bAvgT ? [{ value: bAvgT, label: 'Po tačnom' }] : [])]} />
            <KarticaRekorda korica="duel" boja="crvena" label="Duel" primary={{ value: dWins, label: 'Pobede' }}
              secondary={[{ value: dPlays, label: 'Dueli' }, { value: dLosses, label: 'Porazi' }, { value: dDraws, label: 'Nerešeno' }]} />
            <KarticaRekorda korica="vesanje" boja="zelena" label="Vešanje" primary={{ value: hWins, label: 'Pobede' }}
              secondary={[{ value: hSessions.length, label: 'Partije' }, { value: `${hWinRate}%`, label: 'Uspeh' }]} />
            <KarticaRekorda korica="brzi" boja="ljubicasta" label="Brzi kviz" primary={{ value: qBest, label: 'Rekord' }}
              secondary={[{ value: qSessions.length, label: 'Runde' }, ...(qAvgT ? [{ value: qAvgT, label: 'Po tačnom' }] : [])]} />
          </div>
        </>
      )}
    </Strana>
  )
}
