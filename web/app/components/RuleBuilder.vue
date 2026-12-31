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
    <summary>{{ t('Build a rule', 'Regel erstellen') }}</summary>
    <div class="pair">
      <label
        >{{ t('Every', 'Alle')
        }}<input type="number" min="1" max="1000" v-model.number="interval"
      /></label>
      <select
        :aria-label="t('Frequency', 'Häufigkeit')"
        v-model="monthly"
        @change="days = ['FR']"
      >
        <option :value="false">{{ t('Weeks', 'Wochen') }}</option>
        <option :value="true">{{ t('Months', 'Monate') }}</option>
      </select>
    </div>
    <div v-if="monthly" class="pair">
      <select :aria-label="t('Position', 'Position')" v-model="ordinal">
        <option :value="-1">{{ t('Last', 'Letzte') }}</option>
        <option :key="i" v-for="i in 4" :value="i">{{ i }}.</option>
      </select>
      <select :aria-label="t('Weekday', 'Wochentag')" v-model="days[0]">
        <option :key="code" v-for="code in codes" :value="code">
          {{ label(code) }}
        </option>
      </select>
    </div>
    <div v-else class="flex flex-wrap gap-2">
      <label class="line" :key="code" v-for="code in codes"
        ><input type="checkbox" v-model="days" :value="code" />{{
          label(code)
        }}</label
      >
    </div>
    <button
      type="button"
      :disabled="
        !days.length ||
        !Number.isInteger(interval) ||
        interval < 1 ||
        interval > 1000
      "
      @click="apply"
    >
      {{ t('Replace rule', 'Regel übernehmen') }}
    </button>
  </details>
</template>
