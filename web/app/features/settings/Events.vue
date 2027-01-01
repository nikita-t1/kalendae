<script setup lang="ts">
import ReminderList from '~/features/events/ReminderList.vue'
import { CalendarPlus } from 'lucide-vue-next'
const { prefs, t } = usePreferences()
import { client, sync } from '~/repository'
import { useRepositoryState } from '~/stores/session'
const { state } = useRepositoryState()

const { busy, run, error } = useAction()
const saved = ref(false)
const defaults = computed(() => state.value?.user.preferences)
function save() {
  saved.value = false
  return run(async () => {
    const {
      hour,
      minutes,
      defaultReminders: reminders,
      sun: sunday,
      ampm,
      weekNumbers,
    } = prefs
    if (
      minutes !== 15 &&
      minutes !== 30 &&
      minutes !== 45 &&
      minutes !== 60 &&
      minutes !== 90 &&
      minutes !== 120 &&
      minutes !== 180
    )
      throw new LocalizedError(t('requestInvalid'))
    await client.savePreferences({
      hour,
      minutes,
      reminders,
      sunday,
      ampm,
      weekNumbers,
    })
    saved.value = true
    await sync()
  })
}
function apply() {
  if (!defaults.value) return
  const { sunday, reminders, ...rest } = defaults.value
  Object.assign(prefs, rest, { sun: sunday, defaultReminders: [...reminders] })
  saved.value = true
}
const { writable } = useCalendars()
</script>

<template>
  <section
    class="flex min-w-0 flex-col gap-(--space-md) rounded-(--radius-control) border border-solid border-(--line) bg-(--surface) p-[18px] max-[1061px]:p-[14px]"
  >
    <h2><CalendarPlus />{{ t('msgNewEvents') }}</h2>
    <SelectField
      :label="t('msgDefaultCalendar')"
      v-model="prefs.defaultCalendar"
    >
      <option value="">
        {{ t('msgFirstWritableCalendar') }}
      </option>
      <option :key="c.id" v-for="c in writable" :value="c.id">
        {{ c.name }}
      </option>
    </SelectField>
    <div class="pair grid grid-cols-2 gap-[10px] narrow:grid-cols-1">
      <SelectField :label="t('msgStartTime')" v-model="prefs.hour">
        <option :key="i" v-for="i in 24" :value="i - 1">
          {{ String(i - 1).padStart(2, '0') }}:00
        </option>
      </SelectField>
      <SelectField :label="t('msgDuration')" v-model="prefs.minutes">
        <option
          :key="m"
          v-for="m in [
            ...new Set([15, 30, 45, 60, 90, 120, 180, prefs.minutes]),
          ]"
          :value="m"
        >
          {{ m }} min
        </option>
      </SelectField>
    </div>
    <ReminderList :lang="prefs.lang" v-model="prefs.defaultReminders" />
    <p>{{ t('defaultsInfo') }}</p>
    <ActionButton :disabled="busy" @click="save">{{
      t('defaultsSave')
    }}</ActionButton>
    <ActionButton :disabled="busy || !defaults" @click="apply">
      {{ t('defaultsApply') }}
    </ActionButton>
    <p v-if="error" role="alert">{{ error }}</p>
    <p v-else-if="saved" role="status">{{ t('defaultsOk') }}</p>
  </section>
</template>
