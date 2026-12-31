export const sections = [
  'calendar',
  'agenda',
  'trash',
  'settings',
  'admin',
] as const
export type Section = (typeof sections)[number]
