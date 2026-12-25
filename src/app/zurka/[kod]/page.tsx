import type { Metadata } from 'next'
import Gost from '../Gost'

export const metadata: Metadata = { title: 'Žurka', robots: { index: false } }

export default async function ZurkaSobaPage({ params }: { params: Promise<{ kod: string }> }) {
  const { kod } = await params
  return <Gost kod={kod.slice(0, 6).toUpperCase()} />
}
