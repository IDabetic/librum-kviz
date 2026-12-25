import { BOJE, KoriceNaPolici, type Boja } from './Strana'
import { Logo } from './Logo'

/**
 * Okvir za prijavu, registraciju i lozinku: polica u boji levo (na telefonu gore), obrazac desno.
 *
 * @example <Ulaz boja="plava" naslov="Prijava" korice={['mafija', 'skejter']}>…</Ulaz>
 */
export function Ulaz({ boja, naslov, uvod, korice, children }: { boja: Boja; naslov: string; uvod?: React.ReactNode; korice: string[]; children: React.ReactNode }) {
  return (
    <main className="min-h-dvh grid lg:grid-cols-[1.05fr_1fr]">
      <div className="flex flex-col overflow-hidden" style={{ ...BOJE[boja], borderBottom: '14px solid #14152B' }}>
        <div className="px-5 sm:px-10 pt-8 sm:pt-14 pb-10 flex-1">
          <h1 style={{ fontSize: 'clamp(44px, 8vw, 104px)', letterSpacing: '-0.05em', lineHeight: 0.95 }}>{naslov}</h1>
          {uvod && <div className="mt-5 text-[17px] sm:text-[21px] font-medium leading-snug max-w-md">{uvod}</div>}
        </div>
        <KoriceNaPolici korice={korice} klase="hidden lg:flex px-10" />
      </div>
      <div className="flex flex-col px-5 sm:px-10 py-8 sm:py-14">
        <Logo height={32} />
        <div className="w-full max-w-md mx-auto my-auto py-10">{children}</div>
      </div>
    </main>
  )
}
