import test from 'node:test'
import assert from 'node:assert/strict'
import { Client } from 'pg'
import { drizzle } from 'drizzle-orm/node-postgres'
import { migrate, upgrades } from '../server/database/migrations.ts'

async function isolated(check: (pg: Client) => Promise<void>) {
  assert.equal(
    process.env.PGHOST,
    '127.0.0.1',
    'Use disposable local PostgreSQL',
  )
  const pg = new Client()
  await pg.connect()
  try {
    await pg.query('begin')
    await pg.query('create schema upgrade_test')
    await pg.query('set local search_path = upgrade_test')
    await check(pg)
  } finally {
    await pg.query('rollback')
    await pg.end()
  }
}

for (const from of [0, ...upgrades.map((s) => s.version)]) {
  test('upgrade from v' + from + ' and restart', () =>
    isolated(async (pg) => {
      const db = drizzle(pg)
      if (from) {
        await pg.query('create table migrations(v integer primary key)')
        for (const step of upgrades.slice(0, from)) {
          await db.execute(step.apply)
          await pg.query('insert into migrations values($1)', [step.version])
        }
        await pg.query(
          "insert into accounts(id,name,password) values(gen_random_uuid(),'fixture','test-only')",
        )
        await pg.query(
          "insert into calendars(id,owner,name,color) select gen_random_uuid(),id,'fixture','#ABCDEF' from accounts",
        )
        await pg.query(
          "insert into resources(id,cal,href,uid,ics,data,rev) select gen_random_uuid(),id,'a.ics','stable','fixture','{}',1 from calendars",
        )
      }
      assert.deepEqual(
        await migrate(db),
        upgrades.slice(from).map((s) => s.version),
      )
      assert.deepEqual(await migrate(db), [])
      const result = await pg.query(
        'select uid,display_name,preferences from resources r join calendars c on r.cal=c.id join accounts a on a.id=c.owner',
      )
      assert.deepEqual(
        result.rows,
        from ? [{ uid: 'stable', display_name: '', preferences: null }] : [],
      )
      await pg.query('select seen,created from sessions')
      await pg.query('select action from security_activity')
      await pg.query('insert into migrations values(9999)')
      await assert.rejects(migrate(db), /Unsupported/)
    }),
  )
}

test('failed DDL rolls back schema and migration receipts together', () =>
  isolated(async (pg) => {
    await pg.query(
      'create table migrations(v integer primary key check(v < 5))',
    )
    await pg.query('savepoint before_upgrade')
    await assert.rejects(migrate(drizzle(pg)), /insert into "migrations"/i)
    await pg.query('rollback to before_upgrade')
    assert.deepEqual((await pg.query('select * from migrations')).rows, [])
    assert.equal(
      (await pg.query("select to_regclass('accounts') as t")).rows[0].t,
      null,
    )
  }))
