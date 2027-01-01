import { z } from 'zod'

const point = z.object({
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
})
const request = z.union([
  z.object({
    city: z.string().trim().min(2).max(80),
    language: z.enum(['de', 'en']),
  }),
  point,
])
const places = z.object({
  results: z
    .array(
      point.extend({
        name: z.string(),
        admin1: z.string().optional(),
        country: z.string().optional(),
      }),
    )
    .default([]),
})
const forecast = z.object({
  daily: z.object({
    time: z.array(z.string().date()),
    weather_code: z.array(z.number().nullable()),
    temperature_2m_max: z.array(z.number().nullable()),
    temperature_2m_min: z.array(z.number().nullable()),
  }),
})
function symbol(code: number) {
  if (code === 0) return '☀️'
  if (code <= 2) return '🌤️'
  if (code === 3) return '☁️'
  if (code <= 48) return '🌫️'
  if (code >= 95) return '⛈️'
  if ((code >= 71 && code <= 77) || code >= 85) return '❄️'
  return '🌧️'
}
export function dailyForecast(input: unknown) {
  const { daily: d } = forecast.parse(input)
  const days: Record<string, { icon: string; high: number; low: number }> = {}
  d.time.forEach((date, i) => {
    const code = d.weather_code[i],
      high = d.temperature_2m_max[i],
      low = d.temperature_2m_min[i]
    if (code != null && high != null && low != null)
      days[date] = {
        icon: symbol(code),
        high: Math.round(high),
        low: Math.round(low),
      }
  })
  return { days }
}

async function load(params: z.infer<typeof request>) {
  const search = 'city' in params
  const url = new URL(
    search
      ? 'https://geocoding-api.open-meteo.com/v1/search'
      : 'https://api.open-meteo.com/v1/forecast',
  )
  url.search = new URLSearchParams(
    search
      ? { name: params.city, language: params.language, count: '6' }
      : {
          latitude: params.latitude.toFixed(2),
          longitude: params.longitude.toFixed(2),
          forecast_days: '16',
          timezone: 'auto',
          daily: 'weather_code,temperature_2m_max,temperature_2m_min',
        },
  ).toString()
  const response = await fetch(url, {
    signal: AbortSignal.timeout(8000),
    redirect: 'error',
  })
  if (!response.ok) throw Error('Weather unavailable')
  const data = await response.json()
  if (!search) return dailyForecast(data)
  return {
    places: places.parse(data).results.map((p) => ({
      name: [p.name, p.admin1, p.country].filter(Boolean).join(', '),
      latitude: p.latitude,
      longitude: p.longitude,
    })),
  }
}

const cache = new Map<
  string,
  { expires: number; value: Awaited<ReturnType<typeof load>> }
>()
export async function weather(body: unknown) {
  const params = request.parse(body)
  const key = JSON.stringify(params)
  const cached = cache.get(key)
  if (cached && cached.expires > Date.now()) return cached.value
  const value = await load(params)
  if (cache.size >= 256) cache.delete(cache.keys().next().value!)
  cache.set(key, { expires: Date.now() + 3600000, value })
  return value
}
