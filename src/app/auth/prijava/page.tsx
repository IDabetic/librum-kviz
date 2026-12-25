'use client'

export const dynamic = 'force-dynamic'

import Link from 'next/link'
import { useState, Suspense } from 'react'
import { useRouter, useSearchParams } from 'next/navigation'
import { createClient } from '@/lib/supabase/client'
import { IconBack } from '@/components/icons'
import { Polje } from '@/components/Polje'
import { Poruka } from '@/components/Strana'
import { Ulaz } from '@/components/Ulaz'
import { sendCustomPasswordResetEmail } from '@/lib/password-reset'

function PrijavaForm() {
  const router = useRouter()
  const searchParams = useSearchParams()
  const redirect = searchParams.get('redirect') || '/profil'

  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState('')
  const [loading, setLoading] = useState(false)

  const [forgotMode, setForgotMode] = useState(false)
  const [resetEmail, setResetEmail] = useState('')
  const [resetSent, setResetSent] = useState(false)
  const [resetLoading, setResetLoading] = useState(false)

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    setError('')
    setLoading(true)
    const supabase = createClient()
    const { error } = await supabase.auth.signInWithPassword({ email, password })
    if (error) setError('Pogrešna e-pošta ili lozinka.')
    else { router.push(redirect); router.refresh() }
    setLoading(false)
  }

  async function handleForgot(e: React.FormEvent) {
    e.preventDefault()
    setResetLoading(true)
    await sendCustomPasswordResetEmail(resetEmail)
    setResetSent(true)
    setResetLoading(false)
  }

  if (forgotMode) {
    return (
      <div>
        <button type="button" onClick={() => { setForgotMode(false); setResetSent(false) }} className="inline-flex items-center gap-1 -ml-1 mb-5 min-h-11 text-[15px] font-bold">
          <IconBack size={20} strokeWidth={2.6} />Nazad na prijavu
        </button>
        {resetSent ? (
          <Poruka vrsta="dobro">Mejl je poslat na {resetEmail}. Ako ga ne vidiš, pogledaj i neželjenu poštu.</Poruka>
        ) : (
          <form onSubmit={handleForgot} className="space-y-5">
            <Polje natpis="E-pošta" napomena="Na nju stiže link za novu lozinku." type="email" autoComplete="email" required value={resetEmail} onChange={e => setResetEmail(e.target.value)} />
            <button type="submit" disabled={resetLoading} className="btn btn-primary btn-lg w-full">{resetLoading ? 'Šaljemo…' : 'Pošalji link'}</button>
          </form>
        )}
      </div>
    )
  }

  return (
    <form onSubmit={handleSubmit} className="space-y-5">
      {searchParams.get('potvrdjeno') === '1' && <Poruka vrsta="dobro">Sve je potvrđeno, možeš da se prijaviš.</Poruka>}
      {searchParams.get('greska') === 'potvrda' && <Poruka vrsta="lose">Link za potvrdu je istekao. Registruj se ponovo.</Poruka>}
      {error && <Poruka vrsta="lose">{error}</Poruka>}
      <Polje natpis="E-pošta" type="email" autoComplete="email" required value={email} onChange={e => setEmail(e.target.value)} />
      <Polje natpis="Lozinka" type="password" autoComplete="current-password" required value={password} onChange={e => setPassword(e.target.value)} />
      <button type="submit" disabled={loading} className="btn btn-primary btn-lg w-full">{loading ? 'Prijava…' : 'Prijavi se'}</button>
      <button type="button" onClick={() => { setForgotMode(true); setResetEmail(email) }} className="min-h-11 text-[15px] font-bold underline underline-offset-4">Zaboravljena lozinka</button>
    </form>
  )
}

export default function PrijavaPage() {
  return (
    <Ulaz boja="plava" naslov="Zdravo opet" uvod="Isti nalog važi u aplikaciji i ovde." korice={['mafija', 'skejter', 'osvajanje']}>
      <Suspense><PrijavaForm /></Suspense>
      <p className="mt-8 pt-6 text-[16px]" style={{ borderTop: '1px solid var(--line)', color: 'var(--ink-2)' }}>
        Nemaš nalog? <Link href="/auth/registracija" className="font-bold underline underline-offset-4" style={{ color: 'var(--ink)' }}>Registruj se</Link>
      </p>
    </Ulaz>
  )
}
