import { createHash, randomBytes, randomUUID } from 'node:crypto'
import { z } from 'zod'
export const uuid = () => randomUUID() as string
export const token = () => randomBytes(32).toString('base64url')
export const digest = (s: string) =>
  createHash('sha256').update(s).digest('hex')
export const id = z.string().uuid()
export const loginName = z
  .string()
  .trim()
  .toLowerCase()
  .regex(/^[a-z0-9][a-z0-9_.-]{1,63}$/)
export const color = z.string().regex(/^#[0-9a-f]{6}$/i)
