import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import test from 'node:test'
import { izaberiPartiju } from '../src/lib/kviz/izbor.ts'

const sva = JSON.parse(readFileSync(new URL('../src/lib/kviz/pitanja.json', import.meta.url)))
const tacno = new Map(sva.map(([, p, o, t]) => [p, o[t]]))

test('svako pitanje ima četiri različita odgovora i jedan tačan', () => {
  for (const [oblast, p, o, t] of sva) assert.ok(oblast && p && new Set(o).size === 4 && o[t], p)
})

test('partija: 10 pitanja iz 10 oblasti, tačan odgovor ostaje tačan', () => {
  const partija = izaberiPartiju(sva, new Set())
  assert.equal(partija.length, 10)
  assert.equal(new Set(partija.map(p => p[0])).size, 10)
  for (const [, p, o, t] of partija) assert.equal(o[t], tacno.get(p))
})

test('pitanja se ne ponavljaju dok ih ima, a posle toga partija i dalje postoji', () => {
  const vidjena = new Set(), sve = []
  for (let i = 0; i < Math.floor(sva.length / 10); i++) sve.push(...izaberiPartiju(sva, vidjena).map(p => p[1]))
  assert.equal(new Set(sve).size, sve.length)
  assert.equal(izaberiPartiju(sva, vidjena).length, 10)
})
