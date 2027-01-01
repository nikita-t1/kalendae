<script setup lang="ts">
import { Palette } from 'lucide-vue-next'
const { prefs, t } = usePreferences()
</script>

<template>
  <section
    class="flex min-w-0 flex-col gap-(--space-md) rounded-(--radius-control) border border-solid border-(--line) bg-(--surface) p-[18px] max-[1061px]:p-[14px]"
  >
    <h2><Palette />{{ t('msgAppearanceRegion') }}</h2>
    <div class="pair grid grid-cols-2 gap-[10px] narrow:grid-cols-1">
      <SelectField :label="t('msgLanguage')" v-model="prefs.lang">
        <option value="en">English</option>
        <option value="de">Deutsch</option>
      </SelectField>
      <SelectField :label="t('msgAppearance')" v-model="prefs.theme">
        <option value="system">System</option>
        <option value="light">{{ t('msgLight') }}</option>
        <option value="dark">{{ t('msgDark') }}</option>
        <option value="amoled">AMOLED</option>
      </SelectField>
    </div>
    <SelectField :label="t('msgDisplayTimeZone')" v-model="prefs.zone">
      <option value="local">
        {{ t('msgDeviceTimeZone') }}
      </option>
      <option
        :key="z"
        v-for="z in ['UTC', ...Intl.supportedValuesOf('timeZone')]"
      >
        {{ z }}
      </option>
    </SelectField>
    <CheckField v-model="prefs.sun">{{ t('msgStartWeekOnSunday') }}</CheckField>
    <CheckField v-model="prefs.ampm">{{ t('msg12HourClock') }}</CheckField>
  </section>
</template>
