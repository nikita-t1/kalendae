<script setup lang="ts">
import { Palette } from 'lucide-vue-next'
const { prefs, t } = usePreferences()
</script>

<template>
  <section>
    <h2><Palette />{{ t('Appearance & region', 'Darstellung und Region') }}</h2>
    <div class="pair">
      <label
        >{{ t('Language', 'Sprache')
        }}<select v-model="prefs.lang">
          <option value="en">English</option>
          <option value="de">Deutsch</option>
        </select></label
      >
      <label
        >{{ t('Appearance', 'Design')
        }}<select v-model="prefs.theme">
          <option value="system">System</option>
          <option value="light">{{ t('Light', 'Hell') }}</option>
          <option value="dark">{{ t('Dark', 'Dunkel') }}</option>
          <option value="amoled">AMOLED</option>
        </select></label
      >
    </div>
    <label
      >{{ t('Display time zone', 'Anzeigezeitzone')
      }}<select v-model="prefs.zone">
        <option value="local">
          {{ t('Device time zone', 'Gerätezeitzone') }}
        </option>
        <option
          :key="z"
          v-for="z in ['UTC', ...Intl.supportedValuesOf('timeZone')]"
        >
          {{ z }}
        </option>
      </select></label
    >
    <label class="line"
      ><input type="checkbox" v-model="prefs.sun" />{{
        t('Start week on Sunday', 'Wochenbeginn Sonntag')
      }}</label
    >
    <label class="line"
      ><input type="checkbox" v-model="prefs.ampm" />{{
        t('12-hour clock', '12-Stunden-Format')
      }}</label
    >
  </section>
</template>
