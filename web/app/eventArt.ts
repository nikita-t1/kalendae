import catalog from './event-art.json' with { type: 'json' }

const keywords = new Map<string, string>()
for (const [image, words] of Object.entries(catalog)) {
  for (const word of words) keywords.set(word, image)
}

// Prefer the first matching word in the title, regardless of UI language.
export function eventArt(title: string) {
  for (const word of title.toLowerCase().match(/[\p{L}\p{M}\p{N}]+/gu) ?? []) {
    const image = keywords.get(word)
    if (image) return image
  }
}
