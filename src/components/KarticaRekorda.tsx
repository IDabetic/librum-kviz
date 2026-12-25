import Image from 'next/image'
import { BOJE, type Boja } from './Strana'

type Podatak = { value: number | string; label: string }

/**
 * Rekord u jednoj igri: korica levo, veliki broj i ostali podaci desno, u boji igre.
 *
 * @example <KarticaRekorda korica="pro" boja="plava" label="PRO kviz" primary={{ value: 820, label: 'Rekord' }} secondary={[]} />
 */
export function KarticaRekorda({ korica, boja, label, primary, secondary }: { korica: string; boja: Boja; label: string; primary: Podatak; secondary: Podatak[] }) {
  const prikaz = (v: number | string) => typeof v === 'number' ? v.toLocaleString('sr-RS') : v
  return (
    <div className="rounded-2xl overflow-hidden flex items-end gap-4 pl-4 pr-5 pt-5" style={BOJE[boja]}>
      <Image src={`/korice/${korica}.webp`} alt="" width={440} height={660} sizes="100px" className="w-[92px] h-auto shrink-0 -mb-3" />
      <div className="min-w-0 flex-1 pb-5">
        <h3 className="text-[18px]" style={{ letterSpacing: '-0.02em' }}>{label}</h3>
        <p className="naslov mt-3 text-[44px] leading-none tabular-nums">{prikaz(primary.value)}</p>
        <p className="mt-1 text-[14px] font-medium">{primary.label}</p>
        <dl className="mt-4 flex flex-wrap gap-x-5 gap-y-2">
          {secondary.map(s => <div key={s.label} className="flex flex-col-reverse"><dt className="text-[13px] font-medium">{s.label}</dt><dd className="text-[16px] font-bold tabular-nums">{prikaz(s.value)}</dd></div>)}
        </dl>
      </div>
    </div>
  )
}
