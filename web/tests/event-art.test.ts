import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import test from 'node:test'
import catalog from '../app/event-art.json' with { type: 'json' }
import { eventArt } from '../app/eventArt.ts'

test('both clients have the same drawings and keyword mappings', () => {
  const dart = readFileSync('../mobile/lib/event_keywords.dart', 'utf8')
  assert.ok(Object.keys(catalog).length >= 25)
  for (const [image, words] of Object.entries(catalog)) {
    const file = 'assets/event-art/' + image + '.webp'
    assert.deepEqual(readFileSync('app/' + file), readFileSync('../mobile/' + file))
    for (const word of words) {
      assert.equal(eventArt(word), image)
      assert.ok(dart.includes("'" + word + "': '" + image + "'"))
    }
  }
})

test('title matching uses whole words in title order', () => {
  assert.equal(eventArt('Lunch meeting'), 'lunch')
  assert.equal(eventArt('Zum FRÜHSTÜCK!'), 'breakfast')
  assert.equal(eventArt('Training'), 'gym')
  assert.equal(eventArt('callback, bookshelf'), undefined)
})
