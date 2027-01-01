import type { H3Event } from 'h3'
import { z } from 'zod'
export function fail(statusCode: number, statusMessage: string): never {
  throw createError({ statusCode, statusMessage })
}
export const origin = () =>
  new URL(process.env.APP_URL || 'http://localhost:3000').origin
const failures = new Map<string, number[]>()
export function limit(e: H3Event) {
  const k = getRequestIP(e) || 'local',
    now = Date.now(),
    times = (failures.get(k) || []).filter((t) => t > now - 60000)
  if (times.length >= 30) fail(429, 'Try later')
  times.push(now)
  failures.set(k, times)
}
export async function body(e: H3Event) {
  const chunks: Buffer[] = []
  let size = 0
  for await (const chunk of e.node.req) {
    size += chunk.length
    if (size > 2_000_000) fail(413, 'Request too large')
    chunks.push(chunk)
  }
  return Buffer.concat(chunks).toString('utf8')
}
export function safeError(err: unknown): never {
  if (err instanceof z.ZodError || err instanceof SyntaxError)
    return fail(400, 'Invalid input')
  if (err instanceof Error && 'statusCode' in err) throw err
  const cause = err instanceof Error && err.cause ? err.cause : err
  const code =
    cause instanceof Error && 'code' in cause ? cause.code : undefined
  if (code === '23505') return fail(409, 'Already exists')
  console.error(
    'Internal failure',
    err instanceof Error ? err.name : 'Unknown',
    code,
  )
  return fail(500, 'Internal failure')
}
