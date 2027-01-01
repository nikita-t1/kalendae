import test from 'node:test'
import assert from 'node:assert/strict'
import {createPinia,setActivePinia} from 'pinia'
import {useRepositoryState} from '../app/stores/session.ts'
test('account and permissions follow snapshots, sync state belongs to this Pinia instance',()=>{
 setActivePinia(createPinia())
 const a=useRepositoryState()
 a.state.value={user:{id:'1',name:'test',admin:false},inbox:[],events:[],calendars:[{id:'one',role:'viewer',name:'one',color:'#ffffff'}]}
 a.pending.value=7
 assert.equal(useRepositoryState().user.value?.id,'1')
 assert.deepEqual(a.writable.value,[])
 setActivePinia(createPinia())
 assert.equal(useRepositoryState().pending.value,0)
 assert.equal(useRepositoryState().user.value,undefined)
})
