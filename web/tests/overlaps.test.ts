import test from 'node:test'
import assert from 'node:assert/strict'
import {editEvent,fields} from '../shared/calendar.ts'
import {overlaps} from '../shared/overlaps.ts'

test('overlap accounts for zones, later occurrences and exclusive end',()=>{
 function event(id:string,start:string,end:string,zone:string,rule=''){
   const data=fields.parse({title:id,start,end,zone,rule})
   return {id,...editEvent(id,data),...data,calendarId:'one',rev:'1'}
 }
 const series=event('weekly','2027-01-01T10:00:00','2027-01-01T11:00:00','Europe/Berlin','FREQ=WEEKLY')
 const adjacent=event('next','2027-01-08T10:00:00','2027-01-08T11:00:00','UTC')
 const other=event('busy','2027-01-08T09:30:00','2027-01-08T11:00:00','UTC')
 assert.deepEqual(overlaps(series,[series,adjacent,other,{...other,deleted:'yes'}],'2027-01-01').map(e=>e.title),['busy'])
})
