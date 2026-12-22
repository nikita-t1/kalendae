export const sections = ['calendar', 'agenda', 'trash', 'settings'] as const;
export type Section = (typeof sections)[number];
