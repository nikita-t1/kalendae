<script setup lang="ts">
const { t, prefs } = usePreferences()
const rule = defineModel<string>({ required: true })
const monthly = ref(false)
const interval = ref(1)
const ordinal = ref(-1)
const days = ref(['FR'])
const codes = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU']
function label(code: string) {
  return new Date(2026, 0, 5 + codes.indexOf(code)).toLocaleDateString(
    prefs.lang,
    { weekday: 'short' },
  )
}
function apply() {
  const freq = monthly.value ? 'MONTHLY' : 'WEEKLY'
  const by = monthly.value
    ? ordinal.value + days.value[0]!
    : days.value.join(',')
  rule.value = `FREQ=${freq};INTERVAL=${interval.value};BYDAY=${by}`
}
</script>
<template>
  <details>
    <summary>{{ t('msgBuildARule') }}</summary>
    <div class="pair grid grid-cols-2 gap-[10px] narrow:grid-cols-1">
      <label
        >{{ t('msgEvery')
        }}<input type="number" min="1" max="1000" v-model.number="interval"
      /></label>
      <select
        :aria-label="t('msgFrequency')"
        v-model="monthly"
        @change="days = ['FR']"
      >
        <option :value="false">{{ t('msgWeeks') }}</option>
        <option :value="true">{{ t('msgMonths') }}</option>
      </select>
    </div>
    <div
      v-if="monthly"
      class="pair grid grid-cols-2 gap-[10px] narrow:grid-cols-1"
    >
      <select :aria-label="t('msgPosition')" v-model="ordinal">
        <option :value="-1">{{ t('msgLast') }}</option>
        <option :key="i" v-for="i in 4" :value="i">{{ i }}.</option>
      </select>
      <select :aria-label="t('msgWeekday')" v-model="days[0]">
        <option :key="code" v-for="code in codes" :value="code">
          {{ label(code) }}
        </option>
      </select>
    </div>
    <div v-else class="flex flex-wrap gap-2">
      <label
        class="line flex cursor-pointer items-center gap-[10px] min-h-[32px]"
        :key="code"
        v-for="code in codes"
        ><input type="checkbox" v-model="days" :value="code" />{{
          label(code)
        }}</label
      >
    </div>
    <ActionButton
      type="button"
      :disabled="
        !days.length ||
        !Number.isInteger(interval) ||
        interval < 1 ||
        interval > 1000
      "
      @click="apply"
    >
      {{ t('msgReplaceRule') }}
    </ActionButton>
  </details>
</template>
