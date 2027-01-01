import { relations, sql } from 'drizzle-orm'
import {
  pgTable,
  uuid,
  integer,
  bigint,
  bigserial,
  boolean,
  text,
  jsonb,
  timestamp,
  unique,
  primaryKey,
  index,
  check,
} from 'drizzle-orm/pg-core'
import type { readEvent } from '../../shared/calendar'

const time = () => timestamp({ withTimezone: true })
const rev = () => bigint({ mode: 'bigint' })
export const migrations = pgTable('migrations', { v: integer().primaryKey() })
export const accounts = pgTable('accounts', {
  id: uuid().primaryKey(),
  name: text().unique().notNull(),
  password: text().notNull(),
  admin: boolean().default(false),
  disabled: boolean().default(false),
  displayName: text('display_name').notNull().default(''),
  preferences: jsonb(),
  avatarColor: text('avatar_color').notNull().default('#3F51B5'),
})
const who = () =>
  uuid()
    .references(() => accounts.id)
    .notNull()
export const securityActivity = pgTable(
  'security_activity',
  {
    id: bigserial({ mode: 'bigint' }).primaryKey(),
    userId: uuid('user_id')
      .references(() => accounts.id)
      .notNull(),
    action: text().notNull(),
    kind: text().notNull(),
    at: time().notNull().defaultNow(),
  },
  (t) => [index('activity_user_time').on(t.userId, t.at)],
)
export const sessions = pgTable('sessions', {
  key: text().primaryKey(),
  userId: uuid('user_id')
    .references(() => accounts.id)
    .notNull(),
  kind: text().notNull(),
  label: text().notNull(),
  created: time(),
  seen: time(),
  expires: time().notNull(),
})
export const calendars = pgTable('calendars', {
  id: uuid().primaryKey(),
  owner: who(),
  name: text().notNull(),
  color: text().notNull(),
  rev: rev().default(BigInt(0)),
})
const cal = () =>
  uuid()
    .notNull()
    .references(() => calendars.id)
export const members = pgTable(
  'members',
  { cal: cal(), who: who(), role: text({ enum: ['viewer', 'editor'] }) },
  (t) => [
    primaryKey({ columns: [t.cal, t.who] }),
    check('members_role_check', sql`${t.role} in ('viewer','editor')`),
  ],
)
export const feeds = pgTable('feeds', {
  key: text().primaryKey(),
  cal: cal(),
  created: time().defaultNow(),
})
export const resources = pgTable(
  'resources',
  {
    id: uuid().primaryKey(),
    cal: cal(),
    href: text().notNull(),
    uid: text().notNull(),
    ics: text().notNull(),
    data: jsonb()
      .$type<ReturnType<typeof readEvent>['data'] | Record<string, never>>()
      .notNull(),
    rev: rev().notNull(),
    deleted: time(),
  },
  (t) => [unique().on(t.cal, t.href), unique().on(t.cal, t.uid)],
)
export const journal = pgTable(
  'journal',
  {
    rev: bigserial({ mode: 'bigint' }).primaryKey(),
    cal: cal(),
    resource: uuid().notNull(),
    href: text().notNull(),
    removed: boolean().notNull(),
    actor: uuid().references(() => accounts.id),
    at: time().defaultNow(),
  },
  (t) => [index('journal_cal').on(t.cal, t.rev)],
)
export const history = pgTable('history', {
  rev: rev().primaryKey(),
  resource: uuid().notNull(),
  ics: text().notNull(),
  at: time().defaultNow(),
})
export const receipts = pgTable(
  'receipts',
  { actor: uuid(), op: uuid(), resource: uuid().notNull() },
  (t) => [primaryKey({ columns: [t.actor, t.op] })],
)
export const sources = pgTable('sources', {
  cal: cal().primaryKey(),
  config: jsonb().notNull(),
  checked: time().defaultNow(),
  failed: boolean().default(false),
})
export const inbox = pgTable(
  'inbox',
  {
    recipient: who(),
    rev: rev().references(() => journal.rev, { onDelete: 'cascade' }),
  },
  (t) => [primaryKey({ columns: [t.recipient, t.rev] })],
)
export const accountRelations = relations(accounts, ({ many }) => ({
  owned: many(calendars),
  sessions: many(sessions),
  memberships: many(members),
}))
export const sessionRelations = relations(sessions, ({ one }) => ({
  account: one(accounts, {
    fields: [sessions.userId],
    references: [accounts.id],
  }),
}))
export const calendarRelations = relations(calendars, ({ one, many }) => ({
  account: one(accounts, {
    fields: [calendars.owner],
    references: [accounts.id],
  }),
  members: many(members),
  resources: many(resources),
}))
export const memberRelations = relations(members, ({ one }) => ({
  account: one(accounts, { fields: [members.who], references: [accounts.id] }),
  calendar: one(calendars, {
    fields: [members.cal],
    references: [calendars.id],
  }),
}))
export const resourceRelations = relations(resources, ({ one }) => ({
  calendar: one(calendars, {
    fields: [resources.cal],
    references: [calendars.id],
  }),
}))
