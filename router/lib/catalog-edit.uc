import {extract_profiles} from '/usr/share/gale/lib/profiles.uc';
import {import_profiles} from '/usr/share/gale/lib/profile-import.uc';
import {readfile} from 'fs';
export function edit_catalog(store,method,req){
 let active;try{active=json(readfile('/etc/gale/runtime/active')||'null');}catch(e){}
 let in_use={};for(let id in active?.pool||[])in_use[id]=true;if(active?.profile_id)in_use[active.profile_id]=true;
 if(method=='remove'){
  let ids;try{ids=json(req.ids);}catch(e){die('BAD_PROFILE_SELECTION');}
  if(type(ids)!='array'||!length(ids)||length(ids)>2000)die('BAD_PROFILE_SELECTION');
  for(let id in ids){if(type(id)!='string'||!store.profiles[id])die('BAD_PROFILE');if(in_use[id])die('DISCONNECT_SELECTED_SERVERS_BEFORE_DELETE');}
  let removed={};for(let id in ids){removed[id]=true;delete store.profiles[id];}
  for(let collection in [store.sources||{},store.providers||{}])for(let s in values(collection))if(type(s.profile_ids)=='array')s.profile_ids=filter(s.profile_ids,id=>!removed[id]);
  return {removed:length(keys(removed))};
 }
 let p=store.profiles[req.id];if(!p)die('BAD_PROFILE');
 if(type(req.name)!='string'||!length(trim(req.name))||length(req.name)>160||match(req.name,/[[:cntrl:]]/))die('BAD_SERVER_NAME');
 let changed=false;
 if(req.content){
  if(in_use[req.id])die('DISCONNECT_BEFORE_SERVER_EDIT');
  let parsed=extract_profiles(req.content);if(length(parsed.profiles)!=1||length(parsed.errors))die('EDIT_REQUIRES_ONE_VALID_CONFIGURATION');
  p.model=parsed.profiles[0].model;p.original=parsed.profiles[0].original;p.configuration_id=parsed.profiles[0].id;if(p.model.protocol!='openvpn')delete p.openvpn_auth;changed=true;
 }
 if(req.username||req.password||req.server_override||req.server_port!=null){
  if(in_use[req.id])die('DISCONNECT_BEFORE_SERVER_EDIT');
  if(p.model.protocol!='openvpn')die('OPENVPN_OPTIONS_ONLY');
  let edited=import_profiles({content:p.original,username:req.username,password:req.password,server_override:req.server_override,server_port:req.server_port}).profiles[0];
  p.model=edited.model;p.original=edited.original;p.configuration_id=edited.id;
  if(edited.openvpn_auth)p.openvpn_auth=edited.openvpn_auth;changed=true;
 }
 if(req.tls_mode!=null&&req.tls_mode!=(p.tls_mode||'inherit')){
  if(in_use[req.id])die('DISCONNECT_BEFORE_SECURITY_CHANGE');
  if(!(req.tls_mode in ['inherit','strict','insecure']))die('BAD_TLS_OVERRIDE');
  if(p.model.protocol in ['ikev2','sstp','anyconnect']&&req.tls_mode!='inherit')die('TLS_OVERRIDE_NOT_APPLICABLE');
  if(p.model.security!='tls'&&req.tls_mode!='inherit')die('TLS_OVERRIDE_NOT_APPLICABLE');
  p.tls_mode=req.tls_mode;changed=true;
 }
 p.display_name=trim(req.name);
 if(changed){p.native_status='not_checked';p.native_error=null;p.enabled=false;p.handshake_status='not_tested';for(let key in ['test_history','last_test','last_performance','last_udp_test'])delete p[key];}
 return {updated:true,revalidation_required:changed};
};
