<script setup lang="ts">
import ReminderList from '~/features/events/ReminderList.vue'
import { CalendarPlus } from 'lucide-vue-next'
const { prefs, t } = usePreferences()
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
  </section>
</template>
