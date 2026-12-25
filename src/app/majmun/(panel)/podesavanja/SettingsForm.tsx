'use client'

import { slikaAvatara } from '@/components/Avatar'
import { useState } from 'react'
import Image from 'next/image'
import { useRouter } from 'next/navigation'
import { createClient } from '@/lib/supabase/client'
import { IconCheck, IconLock } from '@/components/icons'
import { sendCustomPasswordResetEmail } from '@/lib/password-reset'
import { promeniLozinku } from './akcije'

const TOTAL_AVATARS = 50
const AVATAR_LIST = Array.from({ length: TOTAL_AVATARS }, (_, i) =>
  `animal_${String(i + 1).padStart(2, '0')}.png`
)
const DEFAULT_AVATAR = 'animal_01.png'

type Profile = {
  id: string
  first_name: string | null
  last_name: string | null
  nickname: string | null
  city: string | null
  avatar: string | null
  role: string
}

export default function SettingsForm({ profile, email }: { profile: Profile; email: string }) {
  const router = useRouter()

  // Profile fields
  const [form, setForm] = useState({
    first_name: profile.first_name || '',
    last_name: profile.last_name || '',
    nickname: profile.nickname || '',
    city: profile.city || '',
  })
  const [avatar, setAvatar] = useState(profile.avatar || DEFAULT_AVATAR)
  const [savingProfile, setSavingProfile] = useState(false)
  const [profileSaved, setProfileSaved] = useState(false)
  const [profileError, setProfileError] = useState('')

  // Password change
  const [currentPw, setCurrentPw] = useState('')
  const [newPw, setNewPw] = useState('')
  const [newPw2, setNewPw2] = useState('')
  const [savingPw, setSavingPw] = useState(false)
  const [pwSaved, setPwSaved] = useState(false)
  const [pwError, setPwError] = useState('')

  // Reset via email (for OAuth users)
  const [sendingReset, setSendingReset] = useState(false)
  const [resetSent, setResetSent] = useState(false)

  async function saveProfile() {
    setProfileError('')
    setSavingProfile(true)
    const supabase = createClient()
    const { error } = await supabase.from('profiles').update({
      first_name: form.first_name,
      last_name: form.last_name,
      nickname: form.nickname,
      city: form.city,
      avatar,
    }).eq('id', profile.id)
    setSavingProfile(false)
    if (error) { setProfileError(error.message); return }
    setProfileSaved(true)
    setTimeout(() => setProfileSaved(false), 2500)
    router.refresh()
  }

  async function changePassword() {
    setPwError('')
    if (newPw.length < 10) { setPwError('Lozinka mora imati najmanje 10 znakova.'); return }
    if (newPw !== newPw2) { setPwError('Lozinke se ne poklapaju.'); return }

    setSavingPw(true)
    const ishod = await promeniLozinku(currentPw, newPw)
    setSavingPw(false)
    if (!ishod.ok) { setPwError(ishod.greska); return }
    setPwSaved(true)
    setCurrentPw(''); setNewPw(''); setNewPw2('')
    setTimeout(() => setPwSaved(false), 3000)
  }

  async function sendResetEmail() {
    setSendingReset(true)
    await sendCustomPasswordResetEmail(email)
    setSendingReset(false)
    setResetSent(true)
    setTimeout(() => setResetSent(false), 5000)
  }

  return (
    <>
      {/* Identity */}
      <div className="card-soft p-6">
        <h2 className="font-bold text-[15px] mb-1 tracking-tight" style={{ color: '#151515' }}>Identitet</h2>
        <p className="text-[12px] mb-5" style={{ color: '#6F6C66' }}>
          Email: <strong>{email}</strong> · Uloga: <strong style={{ color: '#FFD84D' }}>{profile.role.replace('_', ' ')}</strong>
        </p>

        {/* Avatar picker */}
        <p className="text-[11px] font-bold uppercase tracking-widest mb-2" style={{ color: '#6F6C66' }}>Avatar</p>
        <div className="flex items-center gap-4 mb-4">
          <div className="w-14 h-14 rounded-2xl overflow-hidden flex-shrink-0 ring-2" style={{ ['--tw-ring-color' as string]: '#12907E' }}>
            <Image src={avatar.startsWith('animal_') ? `/avatars/${avatar}` : slikaAvatara(avatar) ?? `/avatars/${AVATAR_LIST[0]}`} alt="Avatar" width={56} height={56} className="w-full h-full object-cover" />
          </div>
          <div className="text-[12px]" style={{ color: '#6F6C66' }}>Trenutni avatar</div>
        </div>
        <div className="grid grid-cols-9 sm:grid-cols-13 gap-1.5 mb-5">
          {AVATAR_LIST.map(av => (
            <button key={av} onClick={() => setAvatar(av)}
              className="relative rounded-xl overflow-hidden aspect-square transition-all hover:scale-110"
              style={{
                outline: avatar === av ? '3px solid #12907E' : '1px solid transparent',
                outlineOffset: 2,
              }}>
              <Image src={`/avatars/${av}`} alt={av} width={48} height={48} className="w-full h-full object-cover" />
            </button>
          ))}
        </div>

        <div className="grid sm:grid-cols-2 gap-3 mb-3">
          <input value={form.first_name} onChange={e => setForm(f => ({ ...f, first_name: e.target.value }))} className="input" placeholder="Ime" />
          <input value={form.last_name} onChange={e => setForm(f => ({ ...f, last_name: e.target.value }))} className="input" placeholder="Prezime" />
        </div>
        <div className="grid sm:grid-cols-2 gap-3 mb-4">
          <input value={form.nickname} onChange={e => setForm(f => ({ ...f, nickname: e.target.value }))} className="input" placeholder="Nadimak" />
          <input value={form.city} onChange={e => setForm(f => ({ ...f, city: e.target.value }))} className="input" placeholder="Grad" />
        </div>

        {profileError && (
          <div className="rounded-2xl px-4 py-3 mb-3 text-[13px] font-medium" style={{ background: '#FFE3EA', color: '#C42B4F' }}>{profileError}</div>
        )}

        <button onClick={saveProfile} disabled={savingProfile}
          className="btn btn-md w-full"
          style={profileSaved
            ? { background: '#12907E', color: 'white' }
            : { background: '#12907E', color: 'white' }}>
          {profileSaved ? '✓ Sačuvano' : savingProfile ? 'Čuvanje…' : 'Sačuvaj profil'}
        </button>
      </div>

      {/* Password */}
      <div className="card-soft p-6">
        <h2 className="font-bold text-[15px] mb-1 tracking-tight flex items-center gap-2" style={{ color: '#151515' }}>
          <IconLock size={16} strokeWidth={2.2} className="text-[#6F6C66]" />
          Promena lozinke
        </h2>
        <p className="text-[12px] mb-5" style={{ color: '#6F6C66' }}>
          Upiši trenutnu lozinku, pa novu. Najmanje 10 znakova.
        </p>

        <div className="space-y-3 mb-4">
          <input type="password" value={currentPw} onChange={e => setCurrentPw(e.target.value)}
            className="input" placeholder="Trenutna lozinka" aria-label="Trenutna lozinka" autoComplete="current-password" />
          <input type="password" value={newPw} onChange={e => setNewPw(e.target.value)}
            className="input" placeholder="Nova lozinka" aria-label="Nova lozinka" autoComplete="new-password" />
          <input type="password" value={newPw2} onChange={e => setNewPw2(e.target.value)}
            className="input" placeholder="Ponovi novu lozinku" aria-label="Ponovi novu lozinku" autoComplete="new-password" />
        </div>

        {pwError && (
          <div className="rounded-2xl px-4 py-3 mb-3 text-[13px] font-medium" style={{ background: '#FFE3EA', color: '#C42B4F' }}>{pwError}</div>
        )}

        {pwSaved && (
          <div className="rounded-2xl px-4 py-3 mb-3 text-[13px] font-medium flex items-center gap-2" style={{ background: '#DFF3EE', color: '#0E6F61' }}>
            <IconCheck size={16} className="text-[#0E6F61]" /> Lozinka je promenjena.
          </div>
        )}

        <button onClick={changePassword} disabled={savingPw || !currentPw || !newPw || !newPw2}
          className="btn btn-md w-full mb-4"
          style={pwSaved
            ? { background: '#12907E', color: 'white' }
            : { background: '#12907E', color: 'white' }}>
          {savingPw ? 'Čuvanje…' : 'Promeni lozinku'}
        </button>

        {/* Email reset (works for OAuth-only users without a password) */}
        <div className="pt-4 border-t" style={{ borderColor: '#E7E1D0' }}>
          <p className="text-[12px] mb-3" style={{ color: '#6F6C66' }}>
            Loguješ se preko GitHub-a i nemaš lozinku? Pošalji link na email i postavi prvu lozinku iz mejla.
          </p>
          {resetSent ? (
            <div className="rounded-2xl px-4 py-3 text-[13px] font-medium flex items-center gap-2" style={{ background: '#DFF3EE', color: '#0E6F61' }}>
              <IconCheck size={16} className="text-[#0E6F61]" /> Email poslat — proveri inbox.
            </div>
          ) : (
            <button onClick={sendResetEmail} disabled={sendingReset} className="btn btn-secondary btn-md w-full">
              {sendingReset ? 'Slanje…' : 'Pošalji link na email'}
            </button>
          )}
        </div>
      </div>

    </>
  )
}
