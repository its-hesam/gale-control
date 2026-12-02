import {external_config,external_plan,external_route_conflict,validate_external} from '/usr/share/gale/lib/external-vpn.uc';
import {import_profiles} from '/usr/share/gale/lib/profile-import.uc';
import {delete_source} from '/usr/share/gale/lib/source-delete.uc';
import {connection_request} from '/usr/share/gale/lib/selection.uc';
import {readfile} from 'fs';
import {edit_catalog} from '/usr/share/gale/lib/catalog-edit.uc';
let checks=0;
function check(ok,label){if(!ok)die('TEST_FAILED_'+label);checks++;}
function rejects(fn,code){let actual;try{fn();}catch(e){actual=e.message;}check(actual==code,code);}
for(let protocol in ['anyconnect','sstp','ikev2']){
 let doc={gale_manual:1,protocol:protocol,name:'Fixture',server:'vpn.example.com',port:protocol=='ikev2'?500:443,username:'quoted"user',password:'quote"and\\backslash',remote_id:'vpn.example.com'};
 let profile=import_profiles({content:sprintf('%J',doc)}).profiles[0],config=external_config(profile).config;
 config.inbounds=[{type:'socks',tag:'local',listen:'127.0.0.1',listen_port:17890}];config.model.endpoint.ip='203.0.113.20';
 let plan=external_plan(config,'/tmp/gale-external-0');
 check(plan.local=='198.18.77.1'&&plan.remote=='198.18.77.2','ISOLATION_'+protocol);
 check(json(plan.files['namespace.json']).outbounds[0].bind_interface=='galevpn','BIND_'+protocol);
 check(json(plan.files['proxy.json']).outbounds[0].server==plan.remote,'BRIDGE_'+protocol);
 check(index(plan.files['proxy.json'],doc.password)<0,'NO_SECRET_PROXY_'+protocol);
 check(profile.model.endpoint.ip==null,'NO_STORE_MUTATION_'+protocol);
 check(validate_external(profile).passed,'NATIVE_BRIDGE_SCHEMA_'+protocol);
 rejects(()=>edit_catalog({profiles:{[profile.id]:profile}},'edit',{id:profile.id,name:'Fixture',tls_mode:'insecure'}),'TLS_OVERRIDE_NOT_APPLICABLE');
 if(protocol=='sstp')check(index(plan.files['ppp.options'],'require-mschap-v2')<0&&index(plan.files['ppp.options'],'noauth')>=0&&index(plan.files['ppp.options'],'refuse-mschap')>=0,'SSTP_CLIENT_AUTH_ONLY');
 if(protocol=='sstp')check(index(plan.files['ppp.options'],'password "quote\\"and\\\\backslash"')>=0,'PPP_ESCAPING');
 if(protocol=='ikev2')check(index(plan.files['swanctl.conf'],'if_id_out = 42')>=0&&index(plan.files['swanctl.conf'],'eap-mschapv2')>=0,'IKE_XFRM');
 config.inbounds[0].listen='0.0.0.0';rejects(()=>external_plan(config,'/tmp/gale-external-0'),'BAD_EXTERNAL_LISTENER');
}
let store={sources:{a:{id:'a',url:'https://private.example/',profile_ids:['one','shared']},b:{id:'b',profile_ids:['shared']}},profiles:{one:{id:'one',sources:['a']},shared:{id:'shared',sources:['a','b']}}};
let result=delete_source(store,'a',false);check(!store.sources.a&&store.profiles.one.sources[0]==null&&store.profiles.shared.sources[0]=='b','DETACH_KEEP');
rejects(()=>delete_source(store,'a',true),'BAD_SOURCE_ID');
store.sources.a={id:'a'};store.profiles.one.sources=['a'];result=delete_source(store,'a',true);check(result.removed_profiles==1&&!store.profiles.one&&!!store.profiles.shared,'DELETE_EXCLUSIVE');
let active;try{active=json(readfile('/etc/gale/runtime/active')||'null');}catch(e){}
if(active?.profile_id){let id=active.profile_id,s={profiles:{[id]:{id:id,sources:['a']}},sources:{a:{id:'a'}}};rejects(()=>delete_source(s,'a',true),'DISCONNECT_SOURCE_SERVERS_BEFORE_DELETE');check(!!s.sources.a&&!!s.profiles[id],'ATOMIC_ACTIVE_DELETE');}
check(!external_route_conflict([{dst:'default'},{dst:'192.168.10.0/24'}]),'ROUTES_CLEAR');
check(external_route_conflict([{dst:'198.18.0.0/15'}]),'BROAD_ROUTE_CONFLICT');
check(external_route_conflict([{dst:'198.18.77.0/24'}]),'SUBNET_CONFLICT');
check(external_route_conflict([{dst:'198.18.77.15/32'}]),'LAST_ADDRESS_CONFLICT');
check(!external_route_conflict([{dst:'198.18.77.16/32'}]),'ROUTE_OUTSIDE_POOL');
print(sprintf('EXTERNAL_AND_SOURCE_TESTS_PASSED=%d\n',checks));
