'use client'

export const dynamic = 'force-dynamic'

import Link from 'next/link'
import { useState } from 'react'
import { createClient } from '@/lib/supabase/client'
import { Polje } from '@/components/Polje'
import { Poruka } from '@/components/Strana'
import { Ulaz } from '@/components/Ulaz'

export default function RegistracijaPage() {
  const [form, setForm] = useState({ ime: '', prezime: '', nadimak: '', grad: '', email: '', password: '', password2: '' })
  const [error, setError] = useState('')
  const [loading, setLoading] = useState(false)
  const [success, setSuccess] = useState(false)

  function set(field: string, value: string) {
    setForm(f => ({ ...f, [field]: value }))
  }

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    setError('')

    if (form.password !== form.password2) { setError('Lozinke se ne poklapaju.'); return }
    if (form.password.length < 6) { setError('Lozinka mora da ima najmanje 6 znakova.'); return }

    setLoading(true)
    const supabase = createClient()
    const { error } = await supabase.auth.signUp({
      email: form.email,
      password: form.password,
      options: {
        emailRedirectTo: `${window.location.origin}/auth/callback`,
        data: {
          first_name: form.ime,
          last_name: form.prezime,
          nickname: form.nadimak,
          city: form.grad,
        },
      },
    })

    if (error) {
      setError(error.message === 'User already registered' ? 'Ova e-pošta je već registrovana.' : 'Registracija nije uspela. Proveri podatke i pokušaj ponovo.')
    } else {
      setSuccess(true)
    }
    setLoading(false)
  }

  if (success) {
    return (
      <Ulaz boja="zelena" naslov="Proveri poštu" korice={['zurka', 'jamb', 'karavan']}>
        <p className="text-[18px] leading-relaxed">Poslali smo link za potvrdu na <strong className="break-all">{form.email}</strong>. Otvori ga i odmah si u igri.</p>
        <div className="mt-6"><Poruka vrsta="pazi">Nema mejla? Pogledaj i neželjenu poštu.</Poruka></div>
        <Link href="/" className="inline-block mt-8 text-[16px] font-bold underline underline-offset-4">Početna strana</Link>
      </Ulaz>
    )
  }

  return (
    <Ulaz boja="zelena" naslov="Sedi za sto" uvod="Uz nalog ulaziš u sobe sa društvom i na rang liste. Besplatan je." korice={['zurka', 'jamb', 'karavan']}>
      <form onSubmit={handleSubmit} className="space-y-5">
        {error && <Poruka vrsta="lose">{error}</Poruka>}
        <div className="grid sm:grid-cols-2 gap-5 sm:gap-3">
          <Polje natpis="Ime" autoComplete="given-name" required value={form.ime} onChange={e => set('ime', e.target.value)} />
          <Polje natpis="Prezime" autoComplete="family-name" required value={form.prezime} onChange={e => set('prezime', e.target.value)} />
        </div>
        <Polje natpis="Nadimak" napomena="Njega vide ostali igrači." autoComplete="nickname" value={form.nadimak} onChange={e => set('nadimak', e.target.value)} />
        <Polje natpis="Grad (nije obavezno)" autoComplete="address-level2" value={form.grad} onChange={e => set('grad', e.target.value)} />
        <Polje natpis="E-pošta" type="email" autoComplete="email" required value={form.email} onChange={e => set('email', e.target.value)} />
        <Polje natpis="Lozinka" napomena="Najmanje 6 znakova." type="password" autoComplete="new-password" required value={form.password} onChange={e => set('password', e.target.value)} />
        <Polje natpis="Ponovi lozinku" type="password" autoComplete="new-password" required value={form.password2} onChange={e => set('password2', e.target.value)} />
        <button type="submit" disabled={loading} className="btn btn-primary btn-lg w-full">{loading ? 'Registracija…' : 'Registruj se'}</button>
      </form>
      <p className="mt-8 pt-6 text-[16px]" style={{ borderTop: '1px solid var(--line)', color: 'var(--ink-2)' }}>
        Već imaš nalog? <Link href="/auth/prijava" className="font-bold underline underline-offset-4" style={{ color: 'var(--ink)' }}>Prijavi se</Link>
      </p>
    </Ulaz>
  )
}
