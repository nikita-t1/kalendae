import { readdirSync } from 'node:fs'
import test from 'node:test'
import assert from 'node:assert/strict'
import spec from '../public/openapi.json' with { type: 'json' }

test('every method-specific REST handler maps to a unique OpenAPI operation', () => {
  const handlers = readdirSync('server/api/v1').filter((file) =>
    /\.(get|post)\.ts$/.test(file),
  )
  const ids = new Set<string>()
  const routes = Object.entries(spec.paths).flatMap(([path, methods]) =>
    Object.entries(methods).map(([method, operation]) => {
      assert.ok(!ids.has(operation.operationId))
      ids.add(operation.operationId)
      return path.slice(1) + '.' + method + '.ts'
    }),
  )
  assert.deepEqual(routes.sort(), handlers.sort())
})

test('generated web client encodes query values and keeps operation IDs', async () => {
  const { createClient } = await import('../app/generated/client.ts')
  const calls: unknown[] = []
  const api = createClient(async (path, body) => {
    calls.push([path, body])
    return path.startsWith('history')
      ? []
      : {
          id: '00000000-0000-4000-8000-000000000001',
          calendarId: '00000000-0000-4000-8000-000000000002',
          uid: 'a',
          rev: '1',
          ics: '',
          title: 'a',
          start: '',
          end: '',
          zone: 'UTC',
          notes: '',
          location: '',
          url: '',
          rule: '',
          reminders: [],
          exceptions: [],
        }
  })
  assert.equal(api.exportCalendarUrl('a&b'), '/api/v1/export?id=a%26b')
  await api.history('a&b')
  const op = { id: 'a', calendarId: 'b', opId: 'c', kind: 'delete' as const }
  await api.mutate(op)
  assert.deepEqual(calls, [
    ['history?id=a%26b', undefined],
    ['events', op],
  ])
})

test('every operation specifies errors and concrete success payloads', () => {
  for (const methods of Object.values(spec.paths)) {
    for (const op of Object.values(methods)) {
      assert.equal(op.responses.default.$ref, '#/components/responses/Failure')
      for (const entry of Object.values(op.responses[200].content)) {
        const schema = entry.schema
        assert.ok(
          !(
            'additionalProperties' in schema &&
            schema.additionalProperties === true
          ),
        )
      }
    }
  }
  assert.ok(spec.components.schemas.Preferences.required.includes('reminders'))
  assert.ok(
    spec.paths['/sync'].post.responses[200].content[
      'application/json'
    ].schema.required.includes('cursor'),
  )
  assert.equal(
    spec.components.schemas.Series.properties.data.$ref,
    '#/components/schemas/Fields',
  )
})

test('malformed transport and storage payloads cannot become calendar state or valid operations', async () => {
  const { createClient, parseState, parseMutation } =
    await import('../app/generated/client.ts')
  const user = {
    id: '00000000-0000-4000-8000-000000000001',
    name: 'test',
    displayName: '',
    admin: false,
    avatarColor: '#123456',
  }
  const state = { user, calendars: [], events: [], inbox: [] }
  assert.deepEqual(parseState.parse(state), state)
  assert.throws(() => parseState.parse({ ...state, events: [{ id: user.id }] }))
  assert.throws(() =>
    parseMutation.parse({
      id: user.id,
      calendarId: user.id,
      opId: user.id,
      kind: 'remove',
    }),
  )
  const api = createClient(async () => ({
    ...state,
    reset: false,
    more: false,
    cutoff: '',
    cursor: { scope: 'a', rev: '-1' },
  }))
  await assert.rejects(api.pull({}))
})
