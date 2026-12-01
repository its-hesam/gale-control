import {readFileSync,writeFileSync} from 'node:fs';import {execProcess} from './ssh-transport.mjs';
const target=process.argv[2]||'root@192.168.10.1';if(!/^root@[A-Za-z0-9][A-Za-z0-9.-]*$/.test(target))throw Error('Invalid SSH target');
const stage=JSON.parse(readFileSync('docs/staged-release.json','utf8')),base='/usr/share/gale/releases/'+stage.id;
const script=`import {readfile} from 'fs';
import {edit_catalog} from '${base}/lib/catalog-edit.uc';
import {extract_profiles,metadata} from '${base}/lib/profiles.uc';
import {restore_catalog} from '${base}/lib/backup.uc';
let count=0;
function check(ok,label){if(!ok)die('TEST_FAILED_'+label);count++;}
function rejects(fn,code){let actual='';try{fn();}catch(e){actual=e.message;}check(actual==code,code);}
let raw='vless://11111111-1111-4111-8111-111111111111@198.51.100.10:443?security=tls&type=ws&sni=example.com#Fixture';
let p=extract_profiles(raw).profiles[0],id=p.id,s={schema_version:1,profiles:{},sources:{manual:{profile_ids:[id]}}};s.profiles[id]=p;
edit_catalog(s,'edit',{id:id,name:'My renamed server'});check(metadata(p).name=='My renamed server','RENAME');
rejects(()=>edit_catalog(s,'edit',{id:id,name:''}),'BAD_SERVER_NAME');
let next=replace(raw,'198.51.100.10','198.51.100.11');edit_catalog(s,'edit',{id:id,name:'Edited server',content:next,tls_mode:'insecure'});check(p.id==id&&p.configuration_id!=id&&p.native_status=='not_checked','EDIT_ID');
let restored=restore_catalog({format:'gale-catalog',version:1,store:{...s,sources:{}}});check(restored.profiles[id].id==id&&metadata(restored.profiles[id]).name=='Edited server','BACKUP_ROUNDTRIP');
let a;try{a=json(readfile('/etc/gale/runtime/active')||'null');}catch(e){}
if(a?.profile_id){s.profiles[a.profile_id]={id:a.profile_id,model:p.model};rejects(()=>edit_catalog(s,'remove',{ids:sprintf('%J',[id,a.profile_id])}),'DISCONNECT_SELECTED_SERVERS_BEFORE_DELETE');check(!!s.profiles[id],'ATOMIC_REMOVE');delete s.profiles[a.profile_id];}
let result=edit_catalog(s,'remove',{ids:sprintf('%J',[id])});check(result.removed==1&&!s.profiles[id]&&length(s.sources.manual.profile_ids)==0,'REMOVE_MEMBERSHIPS');
print(sprintf('CATALOG_TESTS_PASSED=%d\\n',count));`;
console.log(await execProcess('ssh',['-o','BatchMode=yes','-o','StrictHostKeyChecking=yes',target,`sh -c 'umask 077; f=$(mktemp /tmp/gale-test-catalog.XXXXXX); cat >"$f"; ucode "$f"; status=$?; rm -f "$f"; exit "$status"'`],script,30000));

const imports=readFileSync('tests/router-import.uc','utf8').replaceAll('/usr/share/gale/lib/',base+'/lib/');
console.log(await execProcess('ssh',['-o','BatchMode=yes','-o','StrictHostKeyChecking=yes',target,`sh -c 'umask 077; f=$(mktemp /tmp/gale-test-import.XXXXXX); cat >"$f"; ucode "$f"; status=$?; rm -f "$f"; exit "$status"'`],imports,30000));

const external=readFileSync('tests/router-external.uc','utf8').replaceAll('/usr/share/gale/lib/',base+'/lib/');
console.log(await execProcess('ssh',['-o','BatchMode=yes','-o','StrictHostKeyChecking=yes',target,`sh -c 'umask 077; f=$(mktemp /tmp/gale-test-external.XXXXXX); cat >"$f"; ucode "$f"; status=$?; rm -f "$f"; exit "$status"'`],external,30000));
