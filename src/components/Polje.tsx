'use client'

import { useId, useState } from 'react'
import { IconEye, IconEyeOff } from './icons'

/**
 * Polje obrasca sa stalnim natpisom; lozinka dobija oko za prikaz.
 *
 * @example <Polje natpis="Lozinka" type="password" autoComplete="current-password" required value={v} onChange={…} />
 */
export function Polje({ natpis, napomena, type = 'text', ...ostalo }: { natpis: string; napomena?: string } & React.InputHTMLAttributes<HTMLInputElement>) {
  const id = useId()
  const [vidi, setVidi] = useState(false)
  const lozinka = type === 'password'
  return (
    <div>
      <label htmlFor={id} className="block mb-1.5 text-[15px] font-bold">{natpis}</label>
      <div className="relative">
        <input {...ostalo} id={id} type={lozinka && vidi ? 'text' : type} aria-describedby={napomena ? `${id}-n` : undefined} className={`input ${lozinka ? 'pr-12' : ''}`} />
        {lozinka && (
          <button type="button" onClick={() => setVidi(v => !v)} aria-label={vidi ? 'Sakrij lozinku' : 'Prikaži lozinku'} className="absolute right-0.5 top-1/2 -translate-y-1/2 w-11 h-11 grid place-items-center" style={{ color: 'var(--ink-2)' }}>
            {vidi ? <IconEyeOff size={20} /> : <IconEye size={20} />}
          </button>
        )}
      </div>
      {napomena && <p id={`${id}-n`} className="mt-1.5 text-[14px]" style={{ color: 'var(--ink-2)' }}>{napomena}</p>}
    </div>
  )
}
