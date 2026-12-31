<script setup lang="ts">
import { Palette } from 'lucide-vue-next'
const { prefs, t } = usePreferences()
</script>

<template>
  <section>
    <h2><Palette />{{ t('msgAppearanceRegion') }}</h2>
    <div class="pair">
      <label
        >{{ t('msgLanguage')
        }}<select v-model="prefs.lang">
          <option value="en">English</option>
          <option value="de">Deutsch</option>
        </select></label
      >
      <label
        >{{ t('msgAppearance')
        }}<select v-model="prefs.theme">
          <option value="system">System</option>
          <option value="light">{{ t('msgLight') }}</option>
          <option value="dark">{{ t('msgDark') }}</option>
          <option value="amoled">AMOLED</option>
        </select></label
      >
    </div>
    <label
      >{{ t('msgDisplayTimeZone')
      }}<select v-model="prefs.zone">
        <option value="local">
          {{ t('msgDeviceTimeZone') }}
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
        t('msgStartWeekOnSunday')
      }}</label
    >
    <label class="line"
      ><input type="checkbox" v-model="prefs.ampm" />{{
        t('msg12HourClock')
      }}</label
    >
  </section>
</template>
