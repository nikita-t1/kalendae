import test from 'node:test'
import assert from 'node:assert/strict'
import { dailyForecast, weather } from '../server/utils/weather.ts'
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
