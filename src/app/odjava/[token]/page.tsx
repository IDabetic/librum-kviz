import type { Metadata } from 'next'
import Link from 'next/link'
import { redirect } from 'next/navigation'
import { z } from 'zod'
import { Poruka } from '@/components/Strana'
import { Ulaz } from '@/components/Ulaz'
import { createAdminClient } from '@/lib/supabase/admin'

export const dynamic = 'force-dynamic'

export const metadata: Metadata = {
  title: 'Odjava od mejlova',
  robots: { index: false, follow: false },
}

/** Server radnja: odjava tek na dugme, jer mejl programi otvaraju linkove sami (provera linkova) i to ne sme da odjavi. */
async function odjavi(formular: FormData) {
  'use server'
  const token = String(formular.get('token') ?? '')
  if (!z.string().uuid().safeParse(token).success) return
  const { error } = await createAdminClient().rpc('mejl_odjavi', { p_token: token })
  if (error) console.error('Odjava od mejlova nije uspela:', error.message)
  redirect(`/odjava/${token}?gotovo=1`)
}

export default async function OdjavaStrana({ params, searchParams }: {
  params: Promise<{ token: string }>
  searchParams: Promise<{ gotovo?: string }>
}) {
  const { token } = await params
  const { gotovo } = await searchParams
  const ispravan = z.string().uuid().safeParse(token).success

  return (
    <Ulaz boja="zuta" naslov={gotovo ? 'Odjavljeno' : 'Odjava od mejlova'} korice={['jamb', 'mafija', 'polica']}>
      {!ispravan ? (
        <Poruka vrsta="lose">Link za odjavu nije ispravan. Otvori ga ponovo iz mejla.</Poruka>
      ) : gotovo ? (
        <p className="text-[18px] leading-relaxed">Više ti nećemo slati obaveštenja o novostima. Nalog i rezultati ostaju kao što su bili.</p>
      ) : (
        <form action={odjavi} className="space-y-6">
          <p className="text-[18px] leading-relaxed">Ne želiš mejlove o novostima Librum igara? Nalog i rezultati ostaju, samo prestaju ovakve poruke.</p>
          <input type="hidden" name="token" value={token} />
          <button type="submit" className="btn btn-primary btn-lg w-full">Odjavi me</button>
        </form>
      )}
      <Link href="/" className="inline-block mt-8 text-[16px] font-bold underline underline-offset-4">Početna strana</Link>
    </Ulaz>
  )
}
