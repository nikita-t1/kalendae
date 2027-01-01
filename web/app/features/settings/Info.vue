<script setup lang="ts">
import { Info } from 'lucide-vue-next'
const { prefs, t } = usePreferences()
const server = location.origin
const { builtAt: buildDate, revision } = useRuntimeConfig().public
</script>

<template>
  <SettingsPanel class="about text-center">
    <h2><Info />Info</h2>
    <img class="self-center" src="/icon.svg" width="72" height="72" alt="" />
    <h3>kalendae</h3>
    <p>
      {{ t('msgASelfHostedCalendarForYourHousehold') }}
    </p>
    <SettingsRow> Version <code>0.1.0-alpha.5-dev</code> </SettingsRow>
    <SettingsRow>
      {{ t('msgBuilt') }}
      <span>
        {{ new Date(buildDate).toLocaleString(prefs.lang) }}
        <code v-if="revision"> · {{ revision }}</code>
      </span>
    </SettingsRow>
    <SettingsRow>
      Server <span>{{ server }}</span>
    </SettingsRow>
    <SettingsRow>
      {{ t('msgLicense') }}
      <a
        href="https://www.gnu.org/licenses/agpl-3.0.html"
        rel="noreferrer"
        target="_blank"
        >AGPL-3.0-or-later</a
      >
    </SettingsRow>
    <details class="text-left">
      <summary class="cursor-pointer text-[var(--focus)]">
        {{ t('msgQuickGuide') }}
      </summary>
      <p>
        {{ t('msgSelectADayAndPressNToAdd') }}
      </p>
    </details>
  </SettingsPanel>
</template>
