import Image from 'next/image'
import spisak from '../../public/avatari/spisak.json'

/**
 * Adresa slike lika. Aplikacija čuva oznaku „s3:2:4”, a stari profili sa veba životinju („animal_07.png”),
 * koja uvek dobija istog lika kao u aplikaciji (AvatarSlika u Stanja.swift).
 *
 * @example slikaAvatara('s3:2:4') // '/avatari/s3_2_4.jpg'
 */
export function slikaAvatara(avatar: string | null | undefined): string | null {
  if (!avatar) return null
  const oznaka = avatar.startsWith('animal_') ? spisak[(Number(avatar.replace(/\D/g, '')) * 7) % spisak.length] : avatar
  return spisak.includes(oznaka) ? `/avatari/${oznaka.replaceAll(':', '_')}.jpg` : null
}

/**
 * Okrugli lik igrača; ko ga nema dobija prvo slovo imena. Ukrasan je, ime uvek stoji pored njega.
 *
 * @example <Avatar avatar={p.avatar} ime="Mila" velicina={48} />
 */
export function Avatar({ avatar, ime, velicina = 44 }: { avatar: string | null | undefined; ime: string; velicina?: number }) {
  const slika = slikaAvatara(avatar)
  const stil = { width: velicina, height: velicina }
  return slika
    ? <Image src={slika} alt="" width={velicina} height={velicina} className="rounded-full object-cover shrink-0" style={stil} />
    : <span aria-hidden className="rounded-full grid place-items-center font-extrabold shrink-0" style={{ ...stil, background: '#F4B90A', color: '#14152B', fontSize: velicina * 0.42 }}>{ime.charAt(0).toUpperCase()}</span>
}
