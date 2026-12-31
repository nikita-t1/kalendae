<script setup lang="ts">
import { Info } from 'lucide-vue-next'
const { prefs, t } = usePreferences()
const server = location.origin
const { builtAt: buildDate, revision } = useRuntimeConfig().public
</script>

<template>
  <section class="about text-center">
    <h2><Info />Info</h2>
    <img class="self-center" src="/icon.svg" width="72" height="72" alt="" />
    <h3>kalendae</h3>
    <p>
      {{
        t(
          'A self-hosted calendar for your household.',
          'Ein selbst gehosteter Kalender für deinen Haushalt.',
        )
      }}
    </p>
    <div class="row data-row">Version <code>0.1.0-alpha.5-dev</code></div>
    <div class="row data-row">
      {{ t('Built', 'Erstellt am') }}
      <span>
        {{ new Date(buildDate).toLocaleString(prefs.lang) }}
        <code v-if="revision"> · {{ revision }}</code>
      </span>
    </div>
    <div class="row data-row">
      Server <span>{{ server }}</span>
    </div>
    <div class="row data-row">
      {{ t('License', 'Lizenz') }}
      <a
        href="https://www.gnu.org/licenses/agpl-3.0.html"
        rel="noreferrer"
        target="_blank"
        >AGPL-3.0-or-later</a
      >
    </div>
    <details class="text-left">
      <summary class="cursor-pointer text-[var(--focus)]">
        {{ t('Quick guide', 'Kurzanleitung') }}
      </summary>
      <p>
        {{
          t(
            'Select a day and press N to add an event. Use Ctrl or ⌘ + K to search. On a phone, swipe the calendar to change months or tap the divider for a week.',
            'Tag auswählen und N für einen neuen Termin drücken. Mit Strg oder ⌘ + K suchen. Auf dem Handy im Kalender wischen, um den Monat zu wechseln, oder für die Woche auf den Trenner tippen.',
          )
        }}
      </p>
    </details>
  </section>
</template>
