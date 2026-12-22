<script setup lang="ts">
import { api, newId, sync, state, enqueue } from '~/repository';
import { splitCalendar, type Calendar } from '~~/shared/calendar';
const { prefs, t } = usePreferences();
const { cal } = useCalendars();
const { error, run } = useAction();
const props = defineProps<{ calendar?: Calendar }>();
const emit = defineEmits<{ close: [] }>();
const close = () => emit('close');
const { accessList, refreshAccess } = useAccess();
const secret = ref('');
const confirm = window.confirm.bind(window);
const subscription = reactive({
  type: 'holidays',
  country: 'DE',
  region: '',
  url: '',
  name: '',
});
const sharing = reactive({ name: '', role: 'viewer' }),
  calForm = reactive({ id: '', color: '#4398EE', name: '' });
const imported = ref<ReturnType<typeof splitCalendar>>([]);
function importFile(e: Event) {
  run(async () => {
    const f = (e.target as HTMLInputElement).files?.[0];
    if (!f) return;
    imported.value = splitCalendar(await f.text()).filter(
      (item) =>
        !state.value?.events.some(
          (r) => r.calendarId === calForm.id && r.uid === item.uid,
        ),
    );
  });
}
function importEvents() {
  run(async () => {
    await enqueue(
      imported.value.map((item) => ({
        opId: newId(),
        id: newId(),
        calendarId: calForm.id,
        kind: 'create',
        ics: item.ics,
      })),
    );
    imported.value = [];
    close();
  });
}

const c = props.calendar;
if (c) {
  Object.assign(calForm, { id: c.id, name: c.name, color: c.color });
  onMounted(() => run(refreshAccess));
}
</script>

<template>
    <h2>{{ t('Calendar', 'Kalender') }}</h2>
    <form
      v-if="!calForm.id || cal(calForm.id)?.role === 'owner'"
      @submit.prevent="
        run(async () => {
          await api('calendars', calForm);
          await sync();
          close();
        })
      "
    >
      <label>Name<input v-model="calForm.name" required /></label>
      <label
        >{{ t('Color', 'Farbe')
        }}<input type="color" v-model="calForm.color"
      /></label>
      <button class="primary">{{ t('Save', 'Speichern') }}</button>
    </form>
    <details v-if="!calForm.id">
      <summary>
        {{ t('Public holidays & subscriptions', 'Feiertage und Abos') }}
      </summary>
      <form
        @submit.prevent="
          run(async () => {
            await api('subscribe', { ...subscription, lang: prefs.lang });
            subscription.url = '';
            await sync();
            close();
          })
        "
      >
        <select v-model="subscription.type">
          <option value="holidays">
            {{ t('Public holidays', 'Feiertage') }}
          </option>
          <option value="ics">WebCal / ICS</option>
        </select>
        <input v-model="subscription.name" placeholder="Name" required />
        <template v-if="subscription.type === 'holidays'">
          <label
            >{{ t('Country code', 'Ländercode')
            }}<input v-model="subscription.country" required maxlength="2"
          /></label>
          <label
            >{{ t('Region code (optional)', 'Region (optional)')
            }}<input
              v-model="subscription.region"
              placeholder="BE, BY, NW…"
              list="regions"
          /></label>
          <datalist id="regions">
            <option
              v-for="r in 'BB BE BW BY HB HE HH MV NI NW RP SH SL SN ST TH'.split(
                ' ',
              )"
              :value="r"
            />
          </datalist>
          <small>date-holidays · CC BY-SA 4.0</small>
        </template>
        <input
          v-else
          v-model="subscription.url"
          type="url"
          required
          placeholder="https://…/calendar.ics"
        />
        <button class="primary">{{ t('Subscribe', 'Abonnieren') }}</button>
      </form>
    </details>
    <template v-if="calForm.id">
      <template v-if="cal(calForm.id)?.source">
        <p>
          {{
            cal(calForm.id)?.failed
              ? t('Refresh failed', 'Aktualisieren fehlgeschlagen')
              : t('Read only', 'Schreibgeschützt')
          }}
        </p>
        <button
          @click="
            run(async () => {
              await api('refresh', { id: calForm.id });
              await sync();
            })
          "
        >
          {{ t('Refresh', 'Aktualisieren') }}
        </button>
        <button
          @click="
            run(async () => {
              if (confirm(t('Remove subscription?', 'Abo entfernen?'))) {
                await api('unsubscribe', { id: calForm.id });
                await sync();
                close();
              }
            })
          "
        >
          {{ t('Unsubscribe', 'Abo entfernen') }}
        </button></template
      >
      <a :href="'/api/v1/export?id=' + calForm.id">Export .ics</a>
      <label v-if="cal(calForm.id)?.role !== 'viewer'"
        >Import .ics<input type="file" accept=".ics" @change="importFile"
      /></label>
      <button v-if="imported.length" @click="importEvents">
        Import {{ imported.length }}
      </button>
      <template v-if="cal(calForm.id)?.role === 'owner'">
        <h3>{{ t('Share with a user', 'Mit Benutzer teilen') }}</h3>
        <form
          @submit.prevent="
            run(async () => {
              await api('share', { ...sharing, calendarId: calForm.id });
              await refreshAccess();
            })
          "
        >
          <input
            v-model="sharing.name"
            required
            :placeholder="t('Username', 'Benutzername')"
          />
          <select v-model="sharing.role">
            <option value="viewer">{{ t('Viewer', 'Lesen') }}</option>
            <option value="editor">{{ t('Editor', 'Bearbeiten') }}</option>
            <option value="remove">{{ t('Remove', 'Entfernen') }}</option>
          </select>
          <button class="primary">{{ t('Apply', 'Übernehmen') }}</button>
        </form>
        <p
          v-for="m in accessList.members.filter(
            (x) => x.cal === calForm.id,
          )"
        >
          {{ m.name }} · {{ m.role }}
        </p>
        <h3>WebCal</h3>
        <button
          @click="
            run(
              async () =>
                (secret = (await api('feeds', { calendarId: calForm.id }))
                  .url),
            )
          "
        >
          {{
            t(
              'Create private subscription link',
              'Privaten Abo-Link erstellen',
            )
          }}
        </button>
      </template></template
    >
  <output v-if="secret">{{ secret }}</output>
  <p v-if="error" role="alert">{{ error }}</p>
</template>
