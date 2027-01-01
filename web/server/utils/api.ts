import { body, fail, origin, safeError } from './http'
import { auth } from './session'
import type { H3Event } from 'h3'
import { z } from 'zod'

export type User = Awaited<ReturnType<typeof auth>>
export type Payload = Record<string, unknown>

async function readPayload(event: H3Event): Promise<Payload> {
  if (
    event.method !== 'POST' ||
    !getHeader(event, 'content-type')?.startsWith('application/json')
  )
    fail(415, 'JSON required')

  const source = getHeader(event, 'origin')
  const android = !source && getHeader(event, 'x-kalendae') === 'android'
  if (!android && source !== origin()) fail(403, 'Origin mismatch')

  return z.record(z.string(), z.unknown()).parse(JSON.parse(await body(event)))
}

// All v1 handlers share the same response policy, including asynchronous errors.
function endpoint<T>(handle: (event: H3Event, payload: Payload) => Promise<T>) {
  return defineEventHandler(async (event) => {
    setHeader(event, 'cache-control', 'no-store')
    try {
      const payload = event.method === 'GET' ? {} : await readPayload(event)
      return await handle(event, payload)
    } catch (error) {
      return safeError(error)
    }
  })
}

export function defineApiGet<T>(
  handle: (user: User, event: H3Event) => Promise<T>,
) {
  return endpoint(async (event) => handle(await auth(event), event))
}

export function defineApiPost<T>(
  handle: (user: User, payload: Payload, event: H3Event) => Promise<T>,
) {
  return endpoint(async (event, payload) =>
    handle(await auth(event), payload, event),
  )
}

export const definePublicGet = endpoint

export function definePublicPost<T>(
  handle: (payload: Payload, event: H3Event) => Promise<T>,
) {
  return endpoint((event, payload) => handle(payload, event))
}
