import { readdirSync } from 'node:fs'
import test from 'node:test'
import assert from 'node:assert/strict'
import spec from '../public/openapi.json' with { type: 'json' }

test('every method-specific REST handler maps to a unique OpenAPI operation', () => {
  const handlers = readdirSync('server/api/v1').filter(file => /\.(get|post)\.ts$/.test(file))
  const ids = new Set<string>()
  const routes = Object.entries(spec.paths).flatMap(([path, methods]) =>
    Object.entries(methods).map(([method, operation]) => {
      assert.ok(!ids.has(operation.operationId))
      ids.add(operation.operationId)
      return path.slice(1) + '.' + method + '.ts'
    }))
  assert.deepEqual(routes.sort(), handlers.sort())
})
