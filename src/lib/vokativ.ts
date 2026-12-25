import tabela from './igre/vokativ.json' with { type: 'json' }

/**
 * Ime u vokativu, ili null kad ime nije u tabeli (nadimci), pa pozdrav ide bez imena.
 *
 * @example vokativ('Mira') // 'Miro'
 */
export function vokativ(ime: string | null | undefined): string | null {
  const prvo = ime?.trim().split(/\s+/)[0]?.toLowerCase() ?? ''
  return Object.hasOwn(tabela, prvo) ? (tabela as Record<string, string>)[prvo] : null
}
