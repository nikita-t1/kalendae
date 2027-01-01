<script setup lang="ts">
import { CloudSun, Search, MapPin } from 'lucide-vue-next'
const { prefs, t, weather } = usePreferences()
const {
  city,
  places,
  searching,
  searchStatus,
  unavailable,
  searchCity,
  choosePlace,
} = weather
</script>

<template>
  <SettingsPanel>
    <h2><CloudSun />{{ t('msgWeather') }}</h2>
    <p>
      {{ t('msgChooseACityForA16DayForecast') }}
      <a href="https://open-meteo.com/" target="_blank" rel="noreferrer"
        >Open-Meteo</a
      >.
    </p>
    <SettingsRow v-if="prefs.place">
      {{ prefs.place.name
      }}<ActionButton @click="choosePlace(null)">
        {{ t('msgTurnOff') }}
      </ActionButton>
    </SettingsRow>
    <p role="status" v-if="unavailable || searchStatus === 'failed'">
      {{ t('msgWeatherUnavailable') }}
    </p>
    <form
      class="city-search flex flex-row gap-2 [&>input]:flex-1"
      @submit.prevent="searchCity"
    >
      <input
        v-model="city"
        :placeholder="t('msgCityOrPostalCode')"
        required
        maxlength="80"
      />
      <ActionButton primary :disabled="searching || city.trim().length < 2">
        <Search />{{ t('msgSearch') }}
      </ActionButton>
    </form>
    <p v-if="searchStatus === 'empty'">
      {{ t('msgNoPlacesFound') }}
    </p>
    <ActionButton
      :key="place.name"
      v-for="place in places"
      @click="choosePlace(place)"
    >
      <MapPin />{{ place.name }}
    </ActionButton>
  </SettingsPanel>
</template>
