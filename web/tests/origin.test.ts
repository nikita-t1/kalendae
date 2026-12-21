import test from 'node:test'
import assert from 'node:assert/strict'
import { allowedOrigin } from '../server/utils/origin.ts'

test('HTTP on private networks requires explicit opt-in', () => {
  for (const host of ['192.168.1.5', '10.0.2.2', '172.31.0.1']) {
    const url = new URL('http://' + host + ':3000')
    assert.equal(allowedOrigin(url, false), false)
    assert.equal(allowedOrigin(url, true), true)
  }
  for (const host of [
    '172.32.0.1',
    '10.example.org',
    'example.org',
    '192.168.1.1.net',
  ]) {
    assert.equal(allowedOrigin(new URL('http://' + host), true), false)
  }
})
