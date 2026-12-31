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
  <section>
    <h2><CloudSun />{{ t('Weather', 'Wetter') }}</h2>
    <p>
      {{
        t(
          'Choose a city for a 16-day forecast in °C. Your server sends the search and city coordinates to',
          'Wähle einen Ort für die 16-Tage-Vorhersage in °C. Dein Server sendet Suchbegriff und Ortskoordinaten an',
        )
      }}
      <a href="https://open-meteo.com/" target="_blank" rel="noreferrer"
        >Open-Meteo</a
      >.
    </p>
    <div v-if="prefs.place" class="row data-row">
      {{ prefs.place.name
      }}<button @click="choosePlace(null)">
        {{ t('Turn off', 'Ausschalten') }}
      </button>
    </div>
    <p role="status" v-if="unavailable || searchStatus === 'failed'">
      {{ t('Weather unavailable', 'Wetter nicht verfügbar') }}
    </p>
    <form
      class="city-search flex flex-row gap-2 [&>input]:flex-1"
      @submit.prevent="searchCity"
    >
      <input
        v-model="city"
        :placeholder="t('City or postal code', 'Ort oder Postleitzahl')"
        required
        maxlength="80"
      />
      <button class="primary" :disabled="searching || city.trim().length < 2">
        <Search />{{ t('Search', 'Suchen') }}
      </button>
    </form>
    <p v-if="searchStatus === 'empty'">
      {{ t('No places found', 'Keine Orte gefunden') }}
    </p>
    <button
      :key="place.name"
      v-for="place in places"
      @click="choosePlace(place)"
    >
      <MapPin />{{ place.name }}
    </button>
  </section>
</template>
