import {test} from 'node:test'
import assert from 'node:assert/strict'
import en from '../app/locales/en.json' with {type:'json'}
import de from '../app/locales/de.json' with {type:'json'}
test('the English and German web catalogs cover the same labels',()=>{
 assert.deepEqual(Object.keys(en).sort(),Object.keys(de).sort())
})

test('navigation and sync feedback have German translations',()=>{
 for(const key of ['ariaMenu','ariaPreviousDay','ariaToggleSidebar','requestLogin','operationDelete'] as const){
   assert.ok(de[key])
   assert.notEqual(en[key],de[key])
 }
})
