'use client'

export const dynamic = 'force-dynamic'

import { useState, Suspense } from 'react'
import Link from 'next/link'
import { useRouter, useSearchParams } from 'next/navigation'
import { Polje } from '@/components/Polje'
import { Poruka } from '@/components/Strana'
import { Ulaz } from '@/components/Ulaz'
import { redeemPasswordResetToken } from '@/lib/password-reset'

type Phase = 'ready' | 'invalid' | 'success'

function NovaLozinkaInner() {
  const router = useRouter()
  const searchParams = useSearchParams()
  const token = searchParams.get('reset')

  const [pw, setPw] = useState('')
  const [pw2, setPw2] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')
  // Phase derives directly from the URL token — no need for state + effect.
  const [phase, setPhase] = useState<Phase>(token ? 'ready' : 'invalid')

  async function submit(e: React.FormEvent) {
    e.preventDefault()
    setError('')
    if (!token) { setPhase('invalid'); return }
    if (pw.length < 6) { setError('Lozinka mora da ima najmanje 6 znakova.'); return }
    if (pw !== pw2) { setError('Lozinke se ne poklapaju.'); return }

    setBusy(true)
    const res = await redeemPasswordResetToken(token, pw)
    setBusy(false)
    if (!res.ok) { setError(res.error); return }
    setPhase('success')
    setTimeout(() => router.push('/auth/prijava?potvrdjeno=1'), 2500)
  }

  return (
    <Ulaz boja="ljubicasta" naslov="Nova lozinka" korice={['uljez', 'agent', 'laznoznacenje']}>
      {phase === 'success' && <Poruka vrsta="dobro">Lozinka je promenjena. Vodimo te na prijavu…</Poruka>}
      {phase === 'invalid' && (
        <div className="space-y-6">
          <Poruka vrsta="lose">Link je istekao ili je već iskorišćen. Zatraži novi na strani za prijavu.</Poruka>
          <Link href="/auth/prijava" className="btn btn-primary btn-lg w-full">Idi na prijavu</Link>
        </div>
      )}
      {phase === 'ready' && (
        <form onSubmit={submit} className="space-y-5">
          <Polje natpis="Nova lozinka" napomena="Najmanje 6 znakova." type="password" autoComplete="new-password" required value={pw} onChange={e => setPw(e.target.value)} />
          <Polje natpis="Ponovi lozinku" type="password" autoComplete="new-password" required value={pw2} onChange={e => setPw2(e.target.value)} />
          {error && <Poruka vrsta="lose">{error}</Poruka>}
          <button type="submit" disabled={busy} className="btn btn-primary btn-lg w-full">{busy ? 'Čuvanje…' : 'Sačuvaj lozinku'}</button>
        </form>
      )}
    </Ulaz>
  )
}

export default function NovaLozinkaPage() {
  return (
    <Suspense>
      <NovaLozinkaInner />
    </Suspense>
  )
}
