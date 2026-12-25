import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import test from 'node:test'

test('nijedno pitanje se ne ponavlja na strani sa odgovorima', () => {
  const izvor = readFileSync(new URL('../src/lib/cesta-pitanja.ts', import.meta.url), 'utf8')
  const pitanja = [...izvor.matchAll(/^ {6}\['([^']+)'/gm)].map(m => m[1])
  assert.ok(pitanja.length > 50)
  assert.equal(new Set(pitanja).size, pitanja.length)
})
