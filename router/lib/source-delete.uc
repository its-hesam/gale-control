import {readfile} from 'fs';
export function delete_source(store,id,remove_profiles){
 if(type(id)!='string'||!store.sources[id])die('BAD_SOURCE_ID');
 let exclusive=[];
 for(let p in values(store.profiles))if(id in (p.sources||[])&&length(p.sources)==1&&!length(p.provider_memberships||[]))push(exclusive,p.id);
 if(remove_profiles){let active;try{active=json(readfile('/etc/gale/runtime/active')||'null');}catch(e){}for(let key in exclusive)if(key==active?.profile_id||key in (active?.pool||[]))die('DISCONNECT_SOURCE_SERVERS_BEFORE_DELETE');}
 for(let p in values(store.profiles))if(id in (p.sources||[])){
  if(remove_profiles&&p.id in exclusive){delete store.profiles[p.id];continue;}
  p.sources=filter(p.sources,key=>key!=id);if(!length(p.sources))p.source_retired=false;
 }
 for(let provider in values(store.providers||{}))if(type(provider.profile_ids)=='array')provider.profile_ids=filter(provider.profile_ids,key=>!!store.profiles[key]);
 for(let key in keys(store.discovery_candidates||{}))if(store.discovery_candidates[key].source_id==id)delete store.discovery_candidates[key];
 delete store.sources[id];
 return {removed:true,removed_profiles:remove_profiles?length(exclusive):0,retained_profiles:remove_profiles?0:length(exclusive)};
};
