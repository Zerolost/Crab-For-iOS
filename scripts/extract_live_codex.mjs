import { createHash } from 'node:crypto'
import { readFile, writeFile } from 'node:fs/promises'
import vm from 'node:vm'
import { resolve } from 'node:path'

const [inputPath, outputPath] = process.argv.slice(2)
if (!inputPath || !outputPath) throw new Error('source and output paths are required')
const source = await readFile(resolve(inputPath), 'utf8')
const start = source.indexOf('ie={')
const end = source.indexOf('},Ge=', start)
if (start < 0 || end < 0) throw new Error('live codex table boundary not found')
const tableSource = source.slice(start + 3, end + 1)
const decode = (value, offset) => [...value].map(character => {
  const code = character.codePointAt(0)
  if (code >= 19968 && code <= 40869) return String.fromCodePoint(19968 + ((code - 19968 - offset) % 20902 + 20902) % 20902)
  if (code >= 97 && code <= 122) return String.fromCodePoint(97 + ((code - 97 - offset) % 26 + 26) % 26)
  if (code >= 65 && code <= 90) return String.fromCodePoint(65 + ((code - 65 - offset) % 26 + 26) % 26)
  return character
}).join('')
let table
try {
  table = vm.runInNewContext(`(${tableSource})`, { t: value => value, g: decode }, { timeout: 2000, contextCodeGeneration: { strings: false, wasm: false } })
} catch (error) {
  const location = error.stack?.match(/evalmachine\\.<anonymous>:(\\d+):(\\d+)/)?.[0] ?? ''
  console.error(`${error.name}: ${error.message} ${location}`)
  process.exit(1)
}
const ids = Object.keys(table)
if (ids.length !== 52) throw new Error(`expected 52 codex entries, received ${ids.length}`)
for (const [id, item] of Object.entries(table)) if (!Array.isArray(item) || item.length !== 3 || item.some(value => typeof value !== 'string')) throw new Error(`unexpected entry shape: ${id}`)
const result = {
  source: 'cubk.cn live 2.6 game.js',
  sourceBytes: Buffer.byteLength(source),
  sourceSha256: createHash('sha256').update(source).digest('hex'),
  tableSymbol: 'ie',
  sourceOffsetBytes: Buffer.byteLength(source.slice(0, start)),
  count: ids.length,
  entries: ids.map(id => ({ id, name: table[id][0], quote1: table[id][1], quote2: table[id][2], status: 'baseline-only-not-native-parity-verified' }))
}
await writeFile(resolve(outputPath), `${JSON.stringify(result, null, 2)}\n`)
console.log(JSON.stringify({ count: result.count, sourceSha256: result.sourceSha256, tableOffsetBytes: result.sourceOffsetBytes, outputBytes: Buffer.byteLength(JSON.stringify(result, null, 2)) }))
