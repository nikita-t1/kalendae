import test from 'node:test'
import {execFileSync} from 'node:child_process'
import {existsSync} from 'node:fs'

test('design tokens match both generated clients', { skip: !existsSync('../scripts/generate-design.mjs') }, () => {
  execFileSync(process.execPath,['../scripts/generate-design.mjs','--check'])
})
