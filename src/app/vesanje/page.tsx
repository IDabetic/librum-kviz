import { vokativ } from '@/lib/vokativ'
import type { Metadata } from 'next'
import { createClient } from '@/lib/supabase/server'
import Header from '@/components/Header'
import Link from 'next/link'
import { IconUsers, IconStar, IconTrophy } from '@/components/icons'
import GameSeoContent from '@/components/GameSeoContent'

import Footer from '@/components/Footer'

export const metadata: Metadata = {
  title: 'Vešanje – igra pogađanja reči online sa hintom',
  description: 'Online igra vešanja na srpskom. Izaberi kategoriju (sport, geografija, istorija, kultura, priroda, predmeti), pročitaj hint i pogodi skrivenu reč. Klasična igra reči online za sve uzraste.',
  keywords: [
    'igra vešanja', 'vešanje online', 'pogađanje reči', 'igra pogađanja reči',
    'online igra vešanja', 'vešanje sa hintom', 'igra reči online',
    'igra vešanja za decu', 'igra vešanja za odrasle', 'zabavna igra reči',
    'online igra vešanja sa kategorijama', 'igra vešanja na srpskom',
    'Librum igre',
  ],
  alternates: { canonical: '/vesanje' },
  openGraph: {
    title: 'Vešanje – online igra pogađanja reči | Librum igre',
    description: 'Klasična igra reči po kategorijama, sa hintom. Sport, geografija, istorija, kultura.',
    url: 'https://kviz.librum.club/vesanje',
    type: 'website',
    images: ['/og-share.jpg?v=7'],
  },
}

const CATEGORIES = [
  { id: 'Sport',      label: 'Sport',      bg: '#E8F6EF', fg: '#0A4C35', emoji: '⚽' },
  { id: 'Geografija', label: 'Geografija', bg: '#E8F6EF', fg: '#0A4C35', emoji: '🌍' },
  { id: 'Istorija',   label: 'Istorija',   bg: '#FFF5E0', fg: '#8A6A12', emoji: '📜' },
  { id: 'Kultura',    label: 'Kultura',    bg: '#FFE3EA', fg: '#C42B4F', emoji: '🎭' },
  { id: 'Priroda',    label: 'Priroda',    bg: '#E8F6EF', fg: '#0A4C35', emoji: '🌿' },
  { id: 'Predmeti',   label: 'Predmeti',   bg: '#EDE5D5', fg: '#1A1B3A', emoji: '⚙️' },
]

export default async function VesanjeLanding() {
  const supabase = await createClient()
  const { data: { user } } = await supabase.auth.getUser()

  // No anon redirect — Googlebot must see this page so it can rank for
  // "igra vešanja online". The category links lead to /vesanje/start
  // which gates the actual play behind login.
  const { data: profile } = user
    ? await supabase.from('profiles').select('first_name').eq('id', user.id).single()
    : { data: null as { first_name: string | null } | null }

  const { data: stats } = user
    ? await supabase
        .from('hangman_sessions')
        .select('won, score')
        .eq('user_id', user.id)
    : { data: null as { won: boolean; score: number }[] | null }
  const total = stats?.length || 0
  const wins = (stats || []).filter(s => s.won).length
  const totalScore = (stats || []).reduce((s, r) => s + (r.score ?? 0), 0)
  const winRate = total > 0 ? Math.round((wins / total) * 100) : 0

  return (
    <div className="min-h-screen">
      <Header />
      <main className="max-w-2xl mx-auto px-4 sm:px-6 py-10 sm:py-14">

        <div className="text-center mb-8">
          <p className="text-[13px] font-bold uppercase tracking-widest mb-2" style={{ color: 'var(--ok)' }}>
            Igra Vešanja
          </p>
          <h1 className="leading-[0.9] mb-3"
            style={{ color: 'var(--ink)', fontSize: 'clamp(48px, 10vw, 84px)', fontWeight: 500 }}>
            Pogodi reč.
          </h1>
          <p className="text-[15px] sm:text-[17px] leading-relaxed" style={{ color: 'var(--ink-2)' }}>
            Imaš <strong>6 života</strong>. Pročitaj hint i pogađaj slovo po slovo —<br />ili se usudi da pogodiš celu reč.
          </p>
        </div>

        {/* Personal stats */}
        {total > 0 ? (
          <div className="card-soft p-5 mb-5">
            <div className="flex items-center gap-3 mb-3">
              <div className="w-10 h-10 rounded-2xl flex items-center justify-center flex-shrink-0" style={{ background: 'var(--warn-50)' }}>
                <IconTrophy size={20} className="text-[var(--warn-t)]" strokeWidth={2.2} />
              </div>
              <p className="font-bold text-[15px] tracking-tight" style={{ color: 'var(--ink)' }}>Tvoja statistika</p>
            </div>
            <div className="grid grid-cols-4 gap-2">
              {[
                { label: 'Igara',   value: total },
                { label: 'Pobeda',  value: wins },
                { label: 'Bodovi',  value: totalScore },
                { label: 'Uspeh',   value: `${winRate}%` },
              ].map(({ label, value }) => (
                <div key={label} className="rounded-xl p-2.5 text-center" style={{ background: 'var(--line)' }}>
                  <div className="font-black text-[15px] tracking-tight" style={{ color: 'var(--ink)' }}>{value}</div>
                  <div className="text-[10px] mt-0.5" style={{ color: 'var(--ink-2)' }}>{label}</div>
                </div>
              ))}
            </div>
          </div>
        ) : (
          <div className="card-soft p-5 mb-5 flex items-center gap-3">
            <div className="w-10 h-10 rounded-2xl flex items-center justify-center flex-shrink-0" style={{ background: 'var(--ok-50)' }}>
              <IconStar size={20} className="text-[var(--ok-t)]" strokeWidth={2.2} />
            </div>
            <p className="text-[14px]" style={{ color: 'var(--ink)' }}>
              Još nisi igrao. <strong>Vreme za prvi pokušaj.</strong>
            </p>
          </div>
        )}

        {/* Categories */}
        <div className="card-soft p-6 sm:p-8 mb-4">
          <h2 className="font-bold text-[16px] mb-4 tracking-tight" style={{ color: 'var(--ink)' }}>
            Izaberi kategoriju
          </h2>
          <div className="grid grid-cols-2 gap-3 mb-5">
            {CATEGORIES.map(c => (
              <Link key={c.id} href={`/vesanje/start?cat=${encodeURIComponent(c.id)}`}
                className="rounded-2xl p-5 transition-all hover:scale-[1.02]"
                style={{ background: c.bg }}>
                <div className="text-3xl mb-2">{c.emoji}</div>
                <div className="font-bold text-[15px] tracking-tight" style={{ color: c.fg }}>{c.label}</div>
              </Link>
            ))}
          </div>
          <Link href="/vesanje/start?cat=random"
            className="btn btn-secondary btn-md w-full">
            🎲 Nasumična kategorija
          </Link>
        </div>

        {/* 2-player mode */}
        <div className="card-soft p-6 mb-4">
          <div className="flex items-center gap-3 mb-3">
            <div className="w-10 h-10 rounded-2xl flex items-center justify-center flex-shrink-0" style={{ background: '#FDC361' }}>
              <IconUsers size={20} className="text-[var(--ink)]" strokeWidth={2.2} />
            </div>
            <div>
              <p className="font-bold text-[15px] tracking-tight" style={{ color: 'var(--ink)' }}>Igra za dvoje</p>
              <p className="text-[12px]" style={{ color: 'var(--ink-2)' }}>Jedan smišlja reč i hint, drugi pogađa</p>
            </div>
          </div>
          <Link href="/vesanje/dvoje" className="btn btn-md w-full"
            style={{ background: '#FDC361', color: 'var(--ink)' }}>
            Dodaj reč
          </Link>
        </div>

        {/* Rules — collapsed-ish */}
        <div className="card-soft p-6 sm:p-7">
          <h2 className="font-bold text-[15px] mb-4 tracking-tight" style={{ color: 'var(--ink)' }}>
            Pravila
          </h2>
          <div className="space-y-3 text-[13px] leading-relaxed" style={{ color: 'var(--ink)' }}>
            <div className="flex gap-2"><span style={{ color: 'var(--ok)' }}>•</span> <span>Imaš <strong>6 života</strong>. Pogrešno slovo = -1 život, -2 boda. Tačno slovo = +5 bodova.</span></div>
            <div className="flex gap-2"><span style={{ color: 'var(--ok)' }}>•</span> <span>Možeš da rizikuješ i pogodiš celu reč. Tačno = pobeda + bonus. Pogrešno = -2 života.</span></div>
            <div className="flex gap-2"><span style={{ color: 'var(--ok)' }}>•</span> <span>Bonus za pobedu bez greške: <strong>+30</strong>. Sa 1-2 greške: <strong>+15</strong>.</span></div>
            <div className="flex gap-2"><span style={{ color: 'var(--ok)' }}>•</span> <span>Razmaci, crtice i interpunkcija se prikazuju odmah.</span></div>
          </div>
        </div>

        <p className="text-center text-[11px] mt-5" style={{ color: 'var(--ink-2)' }}>
          {vokativ(profile?.first_name) ? `Krećemo, ${vokativ(profile?.first_name)}?` : 'Krećemo?'}
        </p>
      </main>
      <GameSeoContent game="vesanje" />
      <Footer />
    </div>
  )
}
