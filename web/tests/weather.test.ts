import test from 'node:test'
import assert from 'node:assert/strict'
import { dailyForecast, weather } from '../server/services/weather.ts'
test('forecast preserves local dates, skips unavailable readings and rounds Celsius', async () => {
  assert.deepEqual(
    dailyForecast({
      daily: {
        time: ['2026-12-31', '2027-01-01', '2027-01-02'],
        weather_code: [0, 71, 63],
        temperature_2m_max: [0, 1.9, null],
        temperature_2m_min: [-4.9, -2, 0],
      },
    }),
    {
      days: {
        '2026-12-31': { icon: '☀️', high: 0, low: -5 },
        '2027-01-01': { icon: '❄️', high: 2, low: -2 },
      },
    },
  )
  await assert.rejects(weather({ latitude: 91, longitude: 10 }))
})
test('weather sends only location parameters and reuses hourly results', async (t) => {
  const calls: URL[] = []
  t.mock.method(globalThis, 'fetch', async (url: URL) => {
    calls.push(url)
    return Response.json(
      url.hostname.startsWith('geocoding-')
        ? {
            results: [
              {
                name: 'Berlin',
                country: 'Germany',
                latitude: 52.521,
                longitude: 13.414,
              },
            ],
          }
        : {
            daily: {
              time: ['2026-12-21'],
              weather_code: [63],
              temperature_2m_max: [6],
              temperature_2m_min: [3],
            },
          },
    )
  })
  const place = { name: 'Berlin, Germany', latitude: 52.521, longitude: 13.414 }
  assert.deepEqual(await weather({ city: 'Berlin', language: 'en' }), {
    places: [place],
  })
  const result = await weather(place)
  assert.deepEqual(result, {
    days: { '2026-12-21': { icon: '🌧️', high: 6, low: 3 } },
  })
  assert.deepEqual(await weather(place), result)
  assert.equal(calls.length, 2)
  assert.equal(calls[0]!.hostname, 'geocoding-api.open-meteo.com')
  assert.equal(calls[1]!.hostname, 'api.open-meteo.com')
  assert.equal(calls[1]!.searchParams.get('latitude'), '52.52')
  assert.equal(calls[1]!.searchParams.get('forecast_days'), '16')
  assert.equal(calls[1]!.searchParams.has('name'), false)
})
