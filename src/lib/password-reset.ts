'use server'

import crypto from 'crypto'
import { createClient } from '@/lib/supabase/server'
import { createAdminClient } from '@/lib/supabase/admin'
import { rateLimit } from '@/lib/rate-limit'

type Result = { ok: true } | { ok: false; error: string }

const FROM = 'Librum igre <noreply@librum.club>'
const SUPPORT = 'info@librum.club'

function emailHtml(resetUrl: string): string {
  return `<!DOCTYPE html>
<html>
<body style="margin:0; padding:0; background:#F3F0E6;">
<div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Helvetica, Arial, sans-serif; max-width: 480px; margin: 0 auto; padding: 32px 24px; color: #151515;">
  <div style="text-align:center; margin-bottom: 32px;">
    <span style="font-size: 24px; font-weight: 900; letter-spacing: -1px;">Librum<span style="color:#12907E;">.</span></span>
  </div>
  <h1 style="font-size: 26px; font-weight: 900; letter-spacing: -1px; margin: 0 0 12px;">Resetuj lozinku</h1>
  <p style="font-size: 15px; color: #6F6C66; line-height: 1.55; margin: 0 0 28px;">
    Primili smo zahtev da resetuješ lozinku za nalog na Librum igrama. Klikni na dugme da postaviš novu.
  </p>
  <p style="text-align:center; margin: 0 0 24px;">
    <a href="${resetUrl}" style="display:inline-block; background:#12907E; color:white; font-weight:600; font-size:15px; padding:14px 32px; border-radius:999px; text-decoration:none;">
      Postavi novu lozinku
    </a>
  </p>
  <p style="font-size: 13px; color: #6F6C66; line-height: 1.5; margin: 0 0 8px;">
    Link važi 1 sat. Ako nisi tražio reset, slobodno ignoriši ovaj mejl — niko ne može da pristupi tvom nalogu bez ovog linka.
  </p>
  <p style="font-size: 12px; color: #6F6C66; word-break: break-all; margin: 16px 0 0;">
    Ako dugme ne radi, otvori ovaj URL ručno:<br/>
    <a href="${resetUrl}" style="color:#12907E;">${resetUrl}</a>
  </p>
  <hr style="border:none; border-top:1px solid #E7E1D0; margin: 32px 0 16px;" />
  <p style="font-size: 11px; color: #6F6C66;">
    Librum igre · <a href="https://kviz.librum.club" style="color:#6F6C66;">kviz.librum.club</a> · ${SUPPORT}
  </p>
</div>
</body></html>`
}

function siteUrl(): string {
  return process.env.NEXT_PUBLIC_SITE_URL || 'https://kviz.librum.club'
}

function sha256(input: string): string {
  return crypto.createHash('sha256').update(input).digest('hex')
}

export async function sendCustomPasswordResetEmail(rawEmail: string): Promise<Result> {
  const email = rawEmail.trim().toLowerCase()
  if (!email) return { ok: false, error: 'Upiši email.' }
  // Najviše 3 mejla za reset na istu adresu u 15 minuta (zaštita tuđeg sandučeta).
  if (!rateLimit(`reset-lozinke:${email}`, 3, 15 * 60_000).ok) {
    return { ok: false, error: 'Previše zahteva. Pokušaj ponovo za 15 minuta.' }
  }

  // Generate raw token (sent in email) and hash (stored in DB)
  const rawToken = crypto.randomBytes(32).toString('base64url')
  const tokenHash = sha256(rawToken)

  // Samo server sme da upiše token (05.11): sa javnim ključem bi napadač upisao svoj heš i preuzeo tuđi nalog.
  const supabase = await createClient()
  const { data: created, error: rpcErr } = await createAdminClient()
    .rpc('request_password_reset', { p_email: email, p_token_hash: tokenHash })

  if (rpcErr) {
    console.error('request_password_reset error:', rpcErr)
    return { ok: false, error: 'Greška u sistemu. Pokušaj ponovo.' }
  }

  // If user doesn't exist, RPC returns false — be silent (don't reveal)
  if (!created) {
    return { ok: true }
  }

  const resetUrl = `${siteUrl()}/auth/nova-lozinka?reset=${rawToken}`
  const resendKey = process.env.RESEND_API_KEY

  // Preferred path: send via Resend with our branded template
  if (resendKey) {
    try {
      const r = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${resendKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          from: FROM,
          to: email,
          subject: 'Resetuj lozinku — Librum igre',
          html: emailHtml(resetUrl),
        }),
      })
      if (r.ok) return { ok: true }
      const text = await r.text()
      console.error('Resend error, falling back to Supabase email:', r.status, text)
      // fall through to Supabase fallback
    } catch (e) {
      console.error('Resend fetch error, falling back to Supabase email:', e)
    }
  }

  // Fallback: use Supabase's built-in mailer. We can't customize the
  // template here, but it ships as soon as it works. The link in the
  // Supabase email goes through their /verify endpoint and then
  // redirects to redirectTo, which carries our raw reset token.
  // /auth/nova-lozinka picks it up the same way as the Resend path.
  const { error: supaErr } = await supabase.auth.resetPasswordForEmail(email, {
    redirectTo: resetUrl,
  })
  if (supaErr) {
    console.error('Supabase resetPasswordForEmail error:', supaErr)
    return { ok: false, error: 'Slanje emaila nije uspelo.' }
  }
  return { ok: true }
}

// Called from /auth/nova-lozinka — exchanges raw reset token for a password change.
export async function redeemPasswordResetToken(rawToken: string, newPassword: string): Promise<Result & { email?: string }> {
  if (!rawToken) return { ok: false, error: 'Nevalidan link.' }
  if (newPassword.length < 6) return { ok: false, error: 'Lozinka mora imati najmanje 6 karaktera.' }

  const tokenHash = sha256(rawToken)
  const { data, error } = await createAdminClient()
    .rpc('reset_password_with_token', { p_token_hash: tokenHash, p_new_password: newPassword })

  if (error) {
    console.error('reset_password_with_token error:', error)
    return { ok: false, error: 'Greška u sistemu. Pokušaj ponovo.' }
  }

  // Function returns jsonb { ok, error?, email? }
  const result = data as { ok: boolean; error?: string; email?: string }
  if (!result?.ok) {
    return { ok: false, error: result?.error || 'Link je istekao ili nevalidan.' }
  }
  return { ok: true, email: result.email }
}
