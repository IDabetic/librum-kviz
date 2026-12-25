import { vokativ } from '@/lib/vokativ'
import type { Metadata } from 'next'
import { createClient } from '@/lib/supabase/server'
import Header from '@/components/Header'
import Link from 'next/link'
import { IconStar, IconTime, IconCheck, IconWrong, IconTrophy } from '@/components/icons'
import GameSeoContent from '@/components/GameSeoContent'

import Footer from '@/components/Footer'

export const metadata: Metadata = {
  title: 'Brzi kviz – tačno netačno kviz za 60 sekundi',
  description: 'Brzi kviz – online tačno netačno kviz na srpskom. Imaš 60 sekundi da osvojiš što više bodova kroz brzinske tvrdnje. Idealan brzinski kviz za pauzu — kratki kviz za telefon i zabavu.',
  keywords: [
    'brzi kviz', 'kviz 60 sekundi', 'tačno netačno kviz', 'brzinski kviz',
    'kratki kviz', 'online tačno netačno', 'kviz za minut', 'kviz za pauzu',
    'zabavni brzi kviz', 'kviz za telefon', 'kviz od 60 sekundi',
    'Librum igre',
  ],
  alternates: { canonical: '/brzi-kviz' },
  openGraph: {
    title: 'Brzi kviz – tačno netačno za 60 sekundi | Librum igre',
    description: 'Tvrdnje, 60 sekundi, koliko stigneš. Brzinski kviz za pauzu.',
    url: 'https://kviz.librum.club/brzi-kviz',
    type: 'website',
    images: ['/og-share.jpg?v=7'],
  },
}

export default async function BrziKvizLanding() {
  const supabase = await createClient()
  const { data: { user } } = await supabase.auth.getUser()

  // No anon redirect — page must be crawlable for "brzi kviz" /
  // "tačno netačno kviz". Play action is gated inside /brzi-kviz/start.
  const { data: profile } = user
    ? await supabase.from('profiles').select('first_name').eq('id', user.id).single()
    : { data: null as { first_name: string | null } | null }

  const { data: best } = user
    ? await supabase
        .from('quick_sessions')
        .select('score, correct_count, wrong_count, accuracy, total_answered')
        .eq('user_id', user.id)
        .order('score', { ascending: false })
        .limit(1)
        .maybeSingle()
    : { data: null as { score: number; correct_count: number; wrong_count: number; accuracy: number; total_answered: number } | null }

  // today's top
  const startOfDay = new Date()
  startOfDay.setHours(0, 0, 0, 0)
  const { data: todayBest } = await supabase
    .from('quick_sessions')
    .select('score, user_id')
    .gte('created_at', startOfDay.toISOString())
    .order('score', { ascending: false })
    .limit(1)
    .maybeSingle()

  // Resolve name from public_profiles (profiles is locked down).
  const todayBestName = todayBest?.user_id
    ? await (async () => {
        const { data: p } = await supabase
          .from('public_profiles')
          .select('first_name, nickname')
          .eq('id', todayBest.user_id)
          .maybeSingle()
        return p?.nickname || p?.first_name || 'Igrač'
      })()
    : null

  return (
    <div className="min-h-screen">
      <Header />
      <main className="max-w-2xl mx-auto px-4 sm:px-6 py-10 sm:py-14">

        <div className="text-center mb-8">
          <p className="text-[13px] font-bold uppercase tracking-widest mb-2" style={{ color: 'var(--ok)' }}>
            Brzi kviz
          </p>
          <h1 className="leading-[0.9] mb-3"
            style={{ color: 'var(--ink)', fontSize: 'clamp(48px, 10vw, 84px)', fontWeight: 500 }}>
            60 sekundi.
          </h1>
          <p className="text-[15px] sm:text-[17px] leading-relaxed" style={{ color: 'var(--ink-2)' }}>
            Tačno ili netačno? Brzo razmišljaj —<br />za jedan minut osvoji što više bodova.
          </p>
        </div>

        {/* Personal best */}
        {best && best.score > 0 ? (
          <div className="card-soft p-5 mb-4">
            <div className="flex items-center gap-3 mb-3">
              <div className="w-10 h-10 rounded-2xl flex items-center justify-center flex-shrink-0" style={{ background: 'var(--warn-50)' }}>
                <IconTrophy size={20} className="text-[var(--warn-t)]" strokeWidth={2.2} />
              </div>
              <p className="font-bold text-[15px] tracking-tight" style={{ color: 'var(--ink)' }}>Tvoj rekord</p>
            </div>
            <div className="grid grid-cols-4 gap-2">
              {[
                { label: 'Bodovi',  value: best.score },
                { label: 'Tačno',   value: best.correct_count },
                { label: 'Pogr.',   value: best.wrong_count },
                { label: 'Tačnost', value: `${Math.round(Number(best.accuracy))}%` },
              ].map(({ label, value }) => (
                <div key={label} className="rounded-xl p-2.5 text-center" style={{ background: 'var(--line)' }}>
                  <div className="font-black text-[15px] tracking-tight" style={{ color: 'var(--ink)' }}>{value}</div>
                  <div className="text-[10px] mt-0.5" style={{ color: 'var(--ink-2)' }}>{label}</div>
                </div>
              ))}
            </div>
          </div>
        ) : (
          <div className="card-soft p-5 mb-4 flex items-center gap-3">
            <div className="w-10 h-10 rounded-2xl flex items-center justify-center flex-shrink-0" style={{ background: 'var(--ok-50)' }}>
              <IconStar size={20} className="text-[var(--ok-t)]" strokeWidth={2.2} />
            </div>
            <p className="text-[14px]" style={{ color: 'var(--ink)' }}>
              Još nemaš rezultat. <strong>Imaš 60 sekundi.</strong>
            </p>
          </div>
        )}

        {/* Today top */}
        {todayBest && todayBest.score > 0 && todayBestName && (
          <div className="card-soft p-4 mb-5 text-center" style={{ background: 'var(--warn-50)', borderColor: 'rgba(255,216,77,0.4)' }}>
            <p className="text-[13px] font-medium" style={{ color: 'var(--warn-t)' }}>
              ⚡ Danas u vrhu: <strong>{todayBestName}</strong> sa <strong>{todayBest.score} bodova</strong>. Možeš li bolje?
            </p>
          </div>
        )}

        {/* Rules */}
        <div className="card-soft p-7 sm:p-8 mb-5">
          <h2 className="font-bold text-[16px] mb-5 tracking-tight" style={{ color: 'var(--ink)' }}>
            Pravila
          </h2>
          <div className="space-y-3.5">
            <Rule color="#E8F6EF" fg="#0A4C35" Icon={IconTime}>
              Imaš <strong>60 sekundi</strong>. Svaka tvrdnja mora da se reši u <strong>10 sekundi</strong> ili kraće.
            </Rule>
            <Rule color="#E8F6EF" fg="#0A4C35" Icon={IconCheck}>
              Tačno → <strong>+10 bodova</strong>. Brzo razmišljanje = više pitanja.
            </Rule>
            <Rule color="#FFE3EA" fg="#C42B4F" Icon={IconWrong}>
              Pogrešno ili istek vremena → <strong>-5 bodova</strong>. Bodovi ne idu ispod nule.
            </Rule>
          </div>
        </div>

        <Link href="/brzi-kviz/start" className="btn btn-primary btn-lg w-full">
          Kreni — 60 sekundi
        </Link>

        <p className="text-center text-[11px] mt-5" style={{ color: 'var(--ink-2)' }}>
          {vokativ(profile?.first_name) ? `Krećemo, ${vokativ(profile?.first_name)}?` : 'Krećemo?'}
        </p>
      </main>
      <GameSeoContent game="brzi" />
      <Footer />
    </div>
  )
}

function Rule({ color, fg, Icon, children }: {
  color: string; fg: string
  Icon: React.ComponentType<{ size?: number; strokeWidth?: number; className?: string }>
  children: React.ReactNode
}) {
  return (
    <div className="flex items-start gap-3">
      <div className="w-9 h-9 rounded-xl flex items-center justify-center flex-shrink-0" style={{ background: color }}>
        <Icon size={16} className={`text-[${fg}]`} strokeWidth={2.2} />
      </div>
      <p className="text-[14px] leading-relaxed pt-1" style={{ color: 'var(--ink)' }}>{children}</p>
    </div>
  )
}
