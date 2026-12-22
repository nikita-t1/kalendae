import type { H3Event } from 'h3'
import { z } from 'zod'
import { auth, body, fail, origin, safeError } from './store'

type User = Awaited<ReturnType<typeof auth>>
type Payload = Record<string, unknown>

async function readPayload(event: H3Event): Promise<Payload> {
  if (!getHeader(event, 'content-type')?.startsWith('application/json'))
    fail(415, 'JSON required')

  const source = getHeader(event, 'origin')
  const android = !source && getHeader(event, 'x-kalendae') === 'android'
  if (!android && source !== origin()) fail(403, 'Origin mismatch')

  return z.record(z.string(), z.unknown()).parse(JSON.parse(await body(event)))
}

// All v1 handlers share the same response policy, including asynchronous errors.
function endpoint<T>(handle: (event: H3Event) => Promise<T>) {
  return defineEventHandler(async (event) => {
    setHeader(event, 'cache-control', 'no-store')
    try {
      return await handle(event)
    } catch (error) {
      return safeError(error)
    }
  })
}

export function defineApiGet<T>(handle: (user: User, event: H3Event) => Promise<T>) {
  return endpoint(async event => handle(await auth(event), event))
}

export function defineApiPost<T>(
  handle: (user: User, payload: Payload, event: H3Event) => Promise<T>,
) {
  return endpoint(async event => {
    const payload = await readPayload(event)
    return handle(await auth(event), payload, event)
  })
}

export const definePublicGet = endpoint

export function definePublicPost<T>(
  handle: (payload: Payload, event: H3Event) => Promise<T>,
) {
  return endpoint(async event => handle(await readPayload(event), event))
}
