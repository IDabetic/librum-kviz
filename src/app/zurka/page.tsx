import type { Metadata } from 'next'
import Gost from './Gost'

export const metadata: Metadata = { title: 'Žurka, uđi kodom', description: 'Upiši kod sa velikog ekrana i igraj kviz sa društvom, bez aplikacije.' }

export default function ZurkaPage() {
  return <Gost />
}
