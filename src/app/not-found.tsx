import type { Metadata } from 'next'
import Link from 'next/link'
import { Strana } from '@/components/Strana'

export const metadata: Metadata = {
  title: 'Strana ne postoji',
  description: 'Tražena strana ne postoji ili je premeštena.',
  robots: { index: false, follow: false },
}

const VEZE = [['/#igre', 'Sve igre'], ['/ranglista', 'Rang lista'], ['/autori-pitanja', 'Autori pitanja'], ['/dodaj-pitanja', 'Dodaj pitanja']] as const

/** Strana za svaku adresu koje nema i za svaki notFound(). */
export default function NotFound() {
  return (
    <Strana boja="ljubicasta" naslov="Ova knjiga nije na polici" korice={['uljez', 'puzzle', 'laznoznacenje']}
      uvod="Strana ne postoji ili je premeštena."
      dodatak={<Link href="/" className="btn btn-lg" style={{ background: '#FFFFFF', color: '#14152B' }}>Početna strana</Link>}>
      <ul>
        {VEZE.map(([href, ime]) => <li key={href} style={{ borderTop: '1px solid var(--line)' }}><Link href={href} className="naslov block py-5 text-[26px] sm:text-[34px] hover:underline underline-offset-8 decoration-4">{ime}</Link></li>)}
      </ul>
    </Strana>
  )
}
