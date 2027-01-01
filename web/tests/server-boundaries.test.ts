import { readFileSync, readdirSync } from 'node:fs'
import { join } from 'node:path'
import test from 'node:test'
import assert from 'node:assert/strict'

function modules(folder: string) {
  return readdirSync(folder, { recursive: true, encoding: 'utf8' })
    .filter((path) => path.endsWith('.ts'))
    .map((path) => join(folder, path))
}

test('routes delegate queries and REST handlers keep the shared request policy', () => {
  for (const file of [...modules('server/api'), ...modules('server/routes')]) {
    const source = readFileSync(file, 'utf8')
    assert.doesNotMatch(source, /drizzle-orm|\bsql\s*`|\bdb\s*\./, file)
    if (file.startsWith('server/api/'))
      assert.match(
        source,
        /export default define(Api|Public)(Get|Post)\(/,
        file,
      )
  }
})

test('service and database modules never read requests or set cookies', () => {
  for (const file of [
    ...modules('server/database'),
    ...modules('server/services'),
  ]) {
    assert.doesNotMatch(
      readFileSync(file, 'utf8'),
      /\b(H3Event|getHeader|setHeader|getCookie|setCookie|defineEventHandler)\b/,
      file,
    )
  }
})
