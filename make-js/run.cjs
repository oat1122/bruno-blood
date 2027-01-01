// Runs every case and every pair in Node and writes what they gave.
const fs = require('fs')
const Async = Object.getPrototypeOf(async function () {}).constructor
const seenBefore = Symbol('seen')
function told(v, up = []) {
  if (v === undefined) return { $: 'undefined' }
  if (v === null || typeof v === 'boolean' || typeof v === 'string') return v
  if (typeof v === 'number') {
    if (Number.isNaN(v)) return { $: 'NaN' }
    if (v === Infinity) return { $: 'Infinity' }
    if (v === -Infinity) return { $: '-Infinity' }
    if (Object.is(v, -0)) return { $: '-0' }
    return v
  }
  if (typeof v === 'function') return { $: 'function' }
  if (typeof v === 'bigint') return { $: 'bigint', text: String(v) }
  if (typeof v === 'symbol') return { $: 'symbol' }
  if (up.includes(v)) return { $: 'cycle' }
  const deeper = [...up, v]
  if (Array.isArray(v)) return Array.from({ length: v.length }, (_, i) => i in v ? told(v[i], deeper) : { $: 'hole' })
  if (v instanceof Error) return { $: 'error', name: v.name, message: v.message }
  if (v instanceof Date) return { $: 'date', ms: told(v.getTime()) }
  if (v instanceof RegExp) return { $: 'regexp', text: String(v) }
  if (v instanceof Map) return { $: 'map', entries: [...v].map(([a, b]) => [told(a, deeper), told(b, deeper)]) }
  if (v instanceof Set) return { $: 'set', items: [...v].map(x => told(x, deeper)) }
  if (v instanceof Promise) return { $: 'promise' }
  return Object.fromEntries(Object.entries(v).map(([k, x]) => [k, told(x, deeper)]))
}
async function main() {
  const parts = (fs.readFileSync('cases1.txt', 'utf8') + fs.readFileSync('cases2.txt', 'utf8')).split(/^@@ /m).slice(1)
  const rows = []
  for (const part of parts) {
    const cut = part.indexOf('\n')
    const name = part.slice(0, cut), js = part.slice(cut + 1).replace(/\n$/, '')
    const lines = []
    let error = null
    try {
      const say = (...v) => { lines.push(v.map(x => told(x))) }
      const quiet = { log() {}, error() {}, info() {}, warn() {}, debug() {} }
      await new Async('out', 'console', js)(say, quiet)
      await new Promise(r => setTimeout(r, 60))
    } catch (e) { error = e instanceof Error ? { name: e.name, message: e.message } : { thrown: told(e) } }
    rows.push(JSON.stringify({ name, js, out: lines, error }))
  }
  fs.writeFileSync('cases.jsonl', rows.join('\n') + '\n')
  const values = ['undefined', 'null', 'true', 'false', '0', '-0', '1', '-1.5', 'NaN', 'Infinity', "''", "'0'", "'1'", "'a'", "' '", "'10'", '[]', '[0]', '[1, 2]', '{}']
  const twos = ['+', '-', '*', '/', '%', '**', '==', '!=', '===', '!==', '<', '<=', '>', '>=', '&&', '||', '??', '&', '|', '^', '<<', '>>', '>>>']
  const ones = ['!', '+', '-', '~', 'typeof ', '!!']
  const pairs = []
  for (const op of ones) for (const a of values) { const js = `${op}(${a})`; pairs.push(JSON.stringify({ js, gives: told(eval(`(${js})`)) })) }
  for (const op of twos) for (const a of values) for (const b of values) { const js = `(${a}) ${op} (${b})`; pairs.push(JSON.stringify({ js, gives: told(eval(js)) })) }
  fs.writeFileSync('pairs.jsonl', pairs.join('\n') + '\n')
  console.log(process.version, rows.length, pairs.length, rows.filter(r => JSON.parse(r).error).map(r => JSON.parse(r).name + ': ' + JSON.stringify(JSON.parse(r).error)))
}
main()
