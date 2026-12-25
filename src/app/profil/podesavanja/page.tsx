'use client'

export const dynamic = 'force-dynamic'

import { useEffect, useState } from 'react'
import { useRouter } from 'next/navigation'
import { createClient } from '@/lib/supabase/client'
import { Avatar } from '@/components/Avatar'
import { Polje } from '@/components/Polje'
import { Poruka, Strana } from '@/components/Strana'
import spisak from '../../../../public/avatari/spisak.json'

export default function PodesavanjaPage() {
  const router = useRouter()

  const [form, setForm] = useState({ first_name: '', last_name: '', nickname: '', city: '' })
  const [avatar, setAvatar] = useState<string>('')
  const [avatarSaved, setAvatarSaved] = useState(false)
  const [avatarError, setAvatarError] = useState(false)
  const [savingAvatar, setSavingAvatar] = useState(false)
  const [loading, setLoading] = useState(true)
  const [saving, setSaving] = useState(false)
  const [saved, setSaved] = useState(false)
  const [error, setError] = useState('')

  const [showDeleteConfirm, setShowDeleteConfirm] = useState(false)
  const [deleteConfirmText, setDeleteConfirmText] = useState('')
  const [deleting, setDeleting] = useState(false)

  const [emailSent, setEmailSent] = useState(false)
  const [sendingReset, setSendingReset] = useState(false)

  useEffect(() => {
    async function load() {
      const supabase = createClient()
      const { data: { user } } = await supabase.auth.getUser()
      if (!user) { router.push('/auth/prijava'); return }
      const { data: profile } = await supabase.from('profiles').select('*').eq('id', user.id).single()
      if (profile) {
        setForm({
          first_name: profile.first_name || '',
          last_name: profile.last_name || '',
          nickname: profile.nickname || '',
          city: profile.city || '',
        })
        setAvatar(profile.avatar || '')
      }
      setLoading(false)
    }
    load()
  }, [router])

  async function handleSaveAvatar() {
    setSavingAvatar(true)
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()
    if (!user) return
    const { error: greska } = await supabase.from('profiles').update({ avatar }).eq('id', user.id)
    setAvatarError(Boolean(greska))
    if (!greska) { setAvatarSaved(true); setTimeout(() => setAvatarSaved(false), 2500) }
    setSavingAvatar(false)
  }

  async function handleSave(e: React.FormEvent) {
    e.preventDefault()
    setSaving(true)
    setError('')
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()
    if (!user) return
    const { error: err } = await supabase.from('profiles').update({
      first_name: form.first_name,
      last_name: form.last_name,
      nickname: form.nickname,
      city: form.city,
    }).eq('id', user.id)
    if (err) setError('Greška pri čuvanju. Pokušaj ponovo.')
    else { setSaved(true); setTimeout(() => setSaved(false), 2500) }
    setSaving(false)
  }

  async function handleResetPassword() {
    setSendingReset(true)
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()
    if (user?.email) {
      const { sendCustomPasswordResetEmail } = await import('@/lib/password-reset')
      await sendCustomPasswordResetEmail(user.email)
      setEmailSent(true)
    }
    setSendingReset(false)
  }

  async function handleDeleteAccount() {
    if (deleteConfirmText !== 'OBRISI') return
    setDeleting(true)
    const supabase = createClient()
    // RPC briše nalog i (kaskadno) profil i rezultate; ranije je ovo samo odjavljivalo.
    const { error } = await supabase.rpc('obrisi_moj_nalog')
    if (error) {
      setDeleting(false)
      alert('Brisanje nije uspelo. Pokušaj ponovo ili piši na info@librum.club.')
      return
    }
    await supabase.auth.signOut()
    router.push('/')
  }

  const ime = form.nickname || form.first_name || 'Igrač'
  const deo = 'pt-10 mt-10'
  const linija = { borderTop: '1px solid var(--line)' }

  return (
    <Strana boja="ljubicasta" naslov="Podešavanja" nazad={{ href: '/profil', ime: 'Profil' }} korice={['agent', 'karavan']} sirina="max-w-2xl">
      {loading ? <p role="status" className="text-[17px]" style={{ color: 'var(--ink-2)' }}>Učitavanje…</p> : (
        <>
          <section>
            <div className="flex items-center gap-5 mb-6">
              <Avatar avatar={avatar} ime={ime} velicina={88} />
              <h2 className="text-[30px]">Tvoj lik</h2>
            </div>
            <div className="grid grid-cols-5 sm:grid-cols-8 gap-2 max-h-[340px] overflow-y-auto p-1.5 rounded-2xl" style={{ background: 'var(--bg-2)' }}>
              {spisak.map((lik, i) => (
                <button key={lik} type="button" onClick={() => setAvatar(lik)} aria-label={`Lik ${i + 1}`} aria-pressed={avatar === lik}
                  className="grid place-items-center rounded-full p-1" style={{ boxShadow: avatar === lik ? 'inset 0 0 0 4px var(--ink)' : undefined }}>
                  <Avatar avatar={lik} ime="" velicina={56} />
                </button>
              ))}
            </div>
            {avatarError && <div className="mt-4"><Poruka vrsta="lose">Lik nije sačuvan. Pokušaj ponovo.</Poruka></div>}
            <button type="button" onClick={handleSaveAvatar} disabled={savingAvatar || !avatar} className="btn btn-primary btn-lg w-full mt-5">
              {avatarSaved ? 'Sačuvano' : savingAvatar ? 'Čuvanje…' : 'Sačuvaj lik'}
            </button>
          </section>

          <section className={deo} style={linija}>
            <h2 className="mb-6 text-[30px]">Lični podaci</h2>
            <form onSubmit={handleSave} className="space-y-5">
              <div className="grid sm:grid-cols-2 gap-5 sm:gap-3">
                <Polje natpis="Ime" autoComplete="given-name" value={form.first_name} onChange={e => setForm(f => ({ ...f, first_name: e.target.value }))} />
                <Polje natpis="Prezime" autoComplete="family-name" value={form.last_name} onChange={e => setForm(f => ({ ...f, last_name: e.target.value }))} />
              </div>
              <Polje natpis="Nadimak" napomena="Na rang listi stoji umesto imena." autoComplete="nickname" value={form.nickname} onChange={e => setForm(f => ({ ...f, nickname: e.target.value }))} />
              <Polje natpis="Grad" autoComplete="address-level2" value={form.city} onChange={e => setForm(f => ({ ...f, city: e.target.value }))} />
              {error && <Poruka vrsta="lose">{error}</Poruka>}
              <button type="submit" disabled={saving} className="btn btn-primary btn-lg w-full">{saved ? 'Sačuvano' : saving ? 'Čuvanje…' : 'Sačuvaj podatke'}</button>
            </form>
          </section>

          <section className={deo} style={linija}>
            <h2 className="text-[30px]">Lozinka</h2>
            <p className="mt-2 mb-5 text-[16px]" style={{ color: 'var(--ink-2)' }}>Link za novu lozinku stiže na tvoju e-poštu.</p>
            {emailSent
              ? <Poruka vrsta="dobro">Mejl je poslat. Ako ga ne vidiš, pogledaj i neželjenu poštu.</Poruka>
              : <button type="button" onClick={handleResetPassword} disabled={sendingReset} className="btn btn-secondary btn-lg w-full">{sendingReset ? 'Slanje…' : 'Pošalji link'}</button>}
          </section>

          <section className={deo} style={linija}>
            <h2 className="text-[30px]">Brisanje naloga</h2>
            <p className="mt-2 mb-5 text-[16px]" style={{ color: 'var(--ink-2)' }}>Trajno brišemo nalog, podatke i sve rezultate. Ne može da se vrati.</p>
            {!showDeleteConfirm ? (
              <button type="button" onClick={() => setShowDeleteConfirm(true)} className="btn btn-secondary btn-lg w-full" style={{ color: 'var(--bad-t)' }}>Obriši nalog</button>
            ) : (
              <div className="space-y-4">
                <Polje natpis="Za potvrdu upiši OBRISI" autoComplete="off" value={deleteConfirmText} onChange={e => setDeleteConfirmText(e.target.value)} />
                <div className="grid grid-cols-2 gap-3">
                  <button type="button" onClick={() => { setShowDeleteConfirm(false); setDeleteConfirmText('') }} className="btn btn-secondary btn-lg">Odustani</button>
                  <button type="button" onClick={handleDeleteAccount} disabled={deleteConfirmText !== 'OBRISI' || deleting} className="btn btn-lg" style={{ background: '#B93A1B', color: '#FFFFFF' }}>{deleting ? 'Brisanje…' : 'Trajno obriši'}</button>
                </div>
              </div>
            )}
          </section>
        </>
      )}
    </Strana>
  )
}
