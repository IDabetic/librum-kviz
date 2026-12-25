import type { Metadata } from 'next'
import Link from 'next/link'
import { Strana } from '@/components/Strana'

export const metadata: Metadata = {
  title: 'Brisanje naloga',
  description: 'Kako da obrišete nalog u aplikaciji Librum igre i koji se podaci brišu.',
  alternates: { canonical: '/brisanje-naloga' },
}

/** Google Play traži javnu stranu za zahtev brisanja naloga (Data safety); sajt nema prijavu, pa su tu oba puta. */
export default function BrisanjeNaloga() {
  return (
    <Strana boja="crvena" naslov="Brisanje naloga" uvod="Ažurirano 25. decembra 2026.">
        <article className="text-[17px] leading-relaxed space-y-11">
          <section className="space-y-3">
            <h2 className="text-[26px]">1. U aplikaciji (odmah)</h2>
            <ol className="list-decimal pl-5 space-y-1">
              <li>Otvorite Librum igre i karticu <strong>Profil</strong>.</li>
              <li>iPhone: dodirnite zupčanik <strong>Podešavanja</strong>, pa na dnu <strong>Obriši nalog</strong>. Android: na dnu profila <strong>Obriši nalog</strong>.</li>
              <li>Potvrdite. Nalog se briše odmah i ne može da se vrati.</li>
            </ol>
          </section>
          <section className="space-y-3">
            <h2 className="text-[26px]">2. Bez aplikacije (e-poštom)</h2>
            <p>
              Pišite sa adrese kojom ste se registrovali na{' '}
              <a href="mailto:info@librum.club?subject=Brisanje%20naloga%20Librum%20igre" className="font-bold underline underline-offset-4">info@librum.club</a>{' '}
              sa naslovom „Brisanje naloga Librum igre” i nadimkom iz igre. Nalog brišemo u roku od 7 dana i javljamo kad je gotovo.
            </p>
          </section>
          <section className="space-y-3">
            <h2 className="text-[26px]">3. Šta se briše</h2>
            <p>Nalog i prijava, profil (nadimak, avatar, ime, prezime, grad, opis), rezultati i rang, objave, komentari, srca, praćenja, poruke, prijave i blokade, partije i izazovi.</p>
          </section>
          <section className="space-y-3">
            <h2 className="text-[26px]">4. Šta ostaje i koliko</h2>
            <p>Tehnički zapisi o greškama i pristupu (bez sadržaja poruka) čuvaju se najviše 90 dana, pa se brišu. Pitanja koja ste predložili, a urednik ih je objavio, ostaju u igri bez vašeg imena. Zbirna statistika odgovora na pitanja ostaje, ali bez ikakve veze sa vama.</p>
          </section>
          <p className="text-[16px]" style={{ color: 'var(--ink-2)' }}>
            Više u <Link href="/politika-privatnosti" className="font-bold underline underline-offset-4">politici privatnosti</Link>.
          </p>
        </article>
    </Strana>
  )
}
