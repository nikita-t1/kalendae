<script setup lang="ts">
import { CalendarPlus } from 'lucide-vue-next'
import ReminderList from '~/ReminderList.vue'
const { prefs, t } = usePreferences()
const { writable } = useCalendars()
</script>

<template>
  <section>
    <h2><CalendarPlus />{{ t('New events', 'Neue Termine') }}</h2>
    <label
      >{{ t('Default calendar', 'Standardkalender')
      }}<select v-model="prefs.defaultCalendar">
        <option value="">
          {{ t('First writable calendar', 'Erster bearbeitbarer Kalender') }}
        </option>
        <option :key="c.id" v-for="c in writable" :value="c.id">
          {{ c.name }}
        </option>
      </select></label
    >
    <div class="pair">
      <label
        >{{ t('Start time', 'Beginn')
        }}<select v-model="prefs.hour">
          <option :key="i" v-for="i in 24" :value="i - 1">
            {{ String(i - 1).padStart(2, '0') }}:00
          </option>
        </select></label
      >
      <label
        >{{ t('Duration', 'Dauer')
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
