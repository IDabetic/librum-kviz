import type { MetadataRoute } from 'next'
import { STRANE_IGARA } from '@/lib/strane-igara'

const BASE = 'https://kviz.librum.club'
/** Menja se kad se menja sadržaj; datum svakog zahteva pretraživači nauče da ignorišu. */
const IZMENJENO = '2026-12-25'

// Same igre žive u aplikaciji, a stare adrese vode na stranu svoje vrste (next.config.ts).
export default function sitemap(): MetadataRoute.Sitemap {
  const pages: { path: string; priority: number; changeFrequency: 'daily' | 'weekly' | 'monthly' }[] = [
    { path: '/',                       priority: 1.0, changeFrequency: 'weekly'  },
    ...STRANE_IGARA.map(s => ({ path: `/${s.slug}`, priority: 0.9, changeFrequency: 'weekly' as const })),
    { path: '/cesta-pitanja',          priority: 0.8, changeFrequency: 'monthly' },
    { path: '/ranglista',            priority: 0.7, changeFrequency: 'daily'   },
    { path: '/dodaj-pitanja',          priority: 0.7, changeFrequency: 'weekly'  },
    { path: '/autori-pitanja',         priority: 0.5, changeFrequency: 'weekly'  },
    { path: '/politika-privatnosti',   priority: 0.3, changeFrequency: 'monthly' },
    { path: '/uslovi-koriscenja',      priority: 0.3, changeFrequency: 'monthly' },
    { path: '/licence-i-izvori',       priority: 0.2, changeFrequency: 'monthly' },
    { path: '/brisanje-naloga',        priority: 0.3, changeFrequency: 'monthly' },
  ]
  return pages.map(p => ({
    url: `${BASE}${p.path}`,
    lastModified: IZMENJENO,
    changeFrequency: p.changeFrequency,
    priority: p.priority,
  }))
}
