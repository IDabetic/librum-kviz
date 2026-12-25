import type { Metadata } from 'next'
import Image from 'next/image'
import { notFound } from 'next/navigation'
import { Prodavnice } from '@/components/Prodavnice'

/** Pozivi koje aplikacija ume da otvori (onOpenURL u LibrumKvizApp.swift). */
const POZIVI: Record<string, { naslov: string; jeKod: boolean }> = {
  drustvo: { naslov: 'Društvo te čeka', jeKod: true },
  duel: { naslov: 'Neko te izaziva na duel', jeKod: true },
  soba: { naslov: 'Društvo te čeka', jeKod: true },
  osvajanje: { naslov: 'Mesto na mapi te čeka', jeKod: true },
  liga: { naslov: 'Liga te čeka', jeKod: true },
  igrac: { naslov: 'Zaprati igrača', jeKod: false },
}
const ISPRAVAN_KOD = /^[A-Za-z0-9-]{3,40}$/

export const metadata: Metadata = {
  title: 'Poziv u igru', description: 'Otvori poziv u aplikaciji Librum igre.', robots: { index: false },
}

/** Strana iza QR koda i podeljenog linka: otvara aplikaciju, a ko je nema dobija prodavnice i kod za ručni unos. */
export default async function PozivPage({ params }: { params: Promise<{ vrsta: string; kod: string }> }) {
  const { vrsta, kod } = await params
  const poziv = Object.hasOwn(POZIVI, vrsta) ? POZIVI[vrsta] : null
  if (!poziv || !ISPRAVAN_KOD.test(kod)) notFound()

  return (
    <main className="min-h-dvh flex flex-col" style={{ background: '#F4B90A', color: '#14152B' }}>
      <div className="flex-1 w-full max-w-md mx-auto px-5 pt-14 pb-10 flex flex-col">
        <h1 style={{ fontSize: 'clamp(42px, 13vw, 60px)', letterSpacing: '-0.05em' }}>{poziv.naslov}</h1>
        {poziv.jeKod && (
          <p className="mt-8"><span className="block text-[15px] font-semibold">Kod</span>
            <span translate="no" className="block text-[48px] leading-tight font-extrabold tracking-[0.08em] select-all">{kod.toUpperCase()}</span></p>
        )}
        <a href={`librumkviz://${vrsta}/${kod}`} className="mt-8 flex items-center justify-center h-14 rounded-2xl text-[18px] font-bold" style={{ background: '#14152B', color: '#FFFFFF' }}>Otvori u aplikaciji</a>
        <p className="mt-10 mb-3 text-[16px] font-semibold">{poziv.jeKod ? 'Nemaš aplikaciju? Preuzmi je, pa upiši kod.' : 'Nemaš aplikaciju? Preuzmi je.'}</p>
        <Prodavnice crna />
      </div>
      <div className="flex items-end justify-center gap-3 px-5" style={{ borderBottom: '14px solid #14152B' }} aria-hidden>
        {['mafija', 'skejter', 'karavan'].map(k => <Image key={k} src={`/korice/${k}.webp`} alt="" width={440} height={660} sizes="110px" className="w-[104px] h-auto" />)}
      </div>
    </main>
  )
}
