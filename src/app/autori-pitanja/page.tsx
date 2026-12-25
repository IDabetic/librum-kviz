import type { Metadata } from 'next'
import Link from 'next/link'
import { BROJ_STEPENICA, Postolje, RedoviListe, type Mesto } from '@/components/Postolje'
import { Strana } from '@/components/Strana'
import { createClient } from '@/lib/supabase/server'
import { oblik } from '@/lib/oblik'
import { ucitajPragBedza } from '@/lib/bedzevi'

// Rang lista autora pitanja. Namerno odvojena od /ranglista: tamo se
// meri igranje po periodima, ovde doprinos bazi, i te dve stvari nemaju
// isti period ni isto merilo.

export const dynamic = 'force-dynamic'

export const metadata: Metadata = {
  title: 'Autori pitanja: ko gradi bazu Librum igara',
  description: 'Rang lista korisnika čija su pitanja prihvaćena i ušla u Librum igre. Pošalji svoja pitanja i nađi se na listi.',
  alternates: { canonical: '/autori-pitanja' },
  openGraph: {
    title: 'Autori pitanja | Librum igre',
    description: 'Ko gradi bazu pitanja Librum igara.',
    url: 'https://kviz.librum.club/autori-pitanja',
    type: 'website',
    images: ['/og-share.jpg?v=7'],
  },
}

type Autor = {
  id: string
  first_name: string | null
  last_name: string | null
  nickname: string | null
  avatar: string | null
  accepted: number
  submissions: number
}

export default async function AutoriPitanjaPage() {
  const supabase = await createClient()
  const prag = await ucitajPragBedza(supabase)
  const { data } = await supabase
    .from('public_question_authors')
    .select('id, first_name, last_name, nickname, avatar, accepted, submissions')
    .order('accepted', { ascending: false })
    .limit(100)

  const autori = (data ?? []) as Autor[]
  const ukupno = autori.reduce((a, b) => a + b.accepted, 0)

  const mesta: Mesto[] = autori.map(a => ({
    id: a.id, avatar: a.avatar, broj: a.accepted, href: `/autor/${a.id}`,
    ime: a.nickname || `${a.first_name ?? ''} ${a.last_name ?? ''}`.trim() || 'Igrač',
  }))
  const imaPostolje = mesta.length >= BROJ_STEPENICA

  return (
    <Strana boja="plava" naslov="Autori pitanja" korice={['pro', 'osvajanje', 'book']} nazad={{ href: '/ranglista', ime: 'Rang lista' }}
      uvod={autori.length === 0
        ? 'Još niko nema prihvaćeno pitanje. Prvo mesto je slobodno.'
        : `${autori.length} ${oblik(autori.length, 'autor', 'autora', 'autora')} i ${ukupno.toLocaleString('sr-RS')} ${oblik(ukupno, 'prihvaćeno pitanje', 'prihvaćena pitanja', 'prihvaćenih pitanja')} u igri.`}
      dodatak={<Link href="/dodaj-pitanja" className="btn btn-lg" style={{ background: '#FFFFFF', color: '#14152B' }}>Dodaj pitanja</Link>}>
      {imaPostolje && <Postolje mesta={mesta.slice(0, BROJ_STEPENICA)} />}
      <div className={imaPostolje ? 'mt-8' : ''}><RedoviListe mesta={imaPostolje ? mesta.slice(BROJ_STEPENICA) : mesta} od={imaPostolje ? BROJ_STEPENICA + 1 : 1} /></div>
      <p className="mt-8 text-[15px]" style={{ color: 'var(--ink-2)' }}>
        Broji se svako prihvaćeno pitanje. Sa {prag} dobijaš oznaku „Autor pitanja” na profilu.
      </p>
    </Strana>
  )
}
