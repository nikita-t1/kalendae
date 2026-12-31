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
      {{ t('msgASelfHostedCalendarForYourHousehold') }}
    </p>
    <div class="row data-row">Version <code>0.1.0-alpha.5-dev</code></div>
    <div class="row data-row">
      {{ t('msgBuilt') }}
      <span>
        {{ new Date(buildDate).toLocaleString(prefs.lang) }}
        <code v-if="revision"> · {{ revision }}</code>
      </span>
    </div>
    <div class="row data-row">
      Server <span>{{ server }}</span>
    </div>
    <div class="row data-row">
      {{ t('msgLicense') }}
      <a
        href="https://www.gnu.org/licenses/agpl-3.0.html"
        rel="noreferrer"
        target="_blank"
        >AGPL-3.0-or-later</a
      >
    </div>
    <details class="text-left">
      <summary class="cursor-pointer text-[var(--focus)]">
        {{ t('msgQuickGuide') }}
      </summary>
      <p>
        {{ t('msgSelectADayAndPressNToAdd') }}
      </p>
    </details>
  </section>
</template>
