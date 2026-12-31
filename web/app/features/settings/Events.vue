<script setup lang="ts">
import ReminderList from '~/features/events/ReminderList.vue'
import { CalendarPlus } from 'lucide-vue-next'
const { prefs, t } = usePreferences()
import { client, state, sync } from '~/repository'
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
  <section>
    <h2><CalendarPlus />{{ t('msgNewEvents') }}</h2>
    <label
      >{{ t('msgDefaultCalendar')
      }}<select v-model="prefs.defaultCalendar">
        <option value="">
          {{ t('msgFirstWritableCalendar') }}
        </option>
        <option :key="c.id" v-for="c in writable" :value="c.id">
          {{ c.name }}
        </option>
      </select></label
    >
    <div class="pair">
      <label
        >{{ t('msgStartTime')
        }}<select v-model="prefs.hour">
          <option :key="i" v-for="i in 24" :value="i - 1">
            {{ String(i - 1).padStart(2, '0') }}:00
          </option>
        </select></label
      >
      <label
        >{{ t('msgDuration')
        }}<select v-model="prefs.minutes">
          <option
            :key="m"
            v-for="m in [
              ...new Set([15, 30, 45, 60, 90, 120, 180, prefs.minutes]),
            ]"
            :value="m"
          >
            {{ m }} min
          </option>
        </select></label
      >
    </div>
    <ReminderList :lang="prefs.lang" v-model="prefs.defaultReminders" />
    <p>{{ t('defaultsInfo') }}</p>
    <button :disabled="busy" @click="save">{{ t('defaultsSave') }}</button>
    <button :disabled="busy || !defaults" @click="apply">
      {{ t('defaultsApply') }}
    </button>
    <p v-if="error" role="alert">{{ error }}</p>
    <p v-else-if="saved" role="status">{{ t('defaultsOk') }}</p>
  </section>
</template>
