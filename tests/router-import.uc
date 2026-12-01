import {import_profiles} from '/usr/share/gale/lib/profile-import.uc';
import {extract_profiles,metadata} from '/usr/share/gale/lib/profiles.uc';
import {core_config} from '/usr/share/gale/lib/adapter.uc';
import {openvpn_config} from '/usr/share/gale/lib/openvpn.uc';
import {restore_catalog} from '/usr/share/gale/lib/backup.uc';
import {stat} from 'fs';
let count=0;
function check(ok,label){if(!ok)die('IMPORT_TEST_FAILED_'+label);count++;}
function rejects(fn,code){let actual='';try{fn();}catch(e){actual=e.message;}check(actual==code,code);}
let raw='client\ndev tun\nproto udp\nremote old.example.com 1194\nremote backup.example.com 1195\nverify-x509-name certificate.example.com name\nauth-user-pass\n<ca>\n-----BEGIN CERTIFICATE-----\nfixture-only\n-----END CERTIFICATE-----\n</ca>\n';
check(import_profiles({content:'# Example client\n   client\nremote vpn.example.com 1194\n'}).profiles[0].model.protocol=='openvpn','COMMENTED_OPENVPN');
let r=import_profiles({content:raw,protocol_hint:'openvpn',name:'My OpenVPN',username:'fixture-user',password:'fixture-password',server_override:'new.example.com',server_port:443}),p=r.profiles[0];
check(p.model.protocol=='openvpn'&&p.model.endpoint.host=='new.example.com'&&p.model.endpoint.port==443,'OVERRIDE');
check(length(p.model.parameters.remotes)==1,'COLLAPSE_REMOTES');
let tcp=import_profiles({content:replace(raw,'remote old.example.com 1194','remote old.example.com 1194 tcp-client'),server_override:'new.example.com'}).profiles[0];check(tcp.model.parameters.remotes[0].protocol=='tcp-client','PRESERVE_REMOTE_PROTOCOL');
check(index(p.original,'certificate.example.com')>=0&&index(p.original,'backup.example.com')<0,'KEEP_CERT_IDENTITY');
check(p.openvpn_auth.username=='fixture-user'&&metadata(p).name=='My OpenVPN','CREDENTIALS_AND_NAME');
check(!exists(metadata(p),'openvpn_auth')&&!exists(metadata(p),'credentials'),'NO_CREDENTIAL_LEAK');
rejects(()=>import_profiles({content:raw,username:'only-user'}),'BAD_OPENVPN_CREDENTIAL');
rejects(()=>import_profiles({content:raw,server_override:'bad.example.com; reboot'}),'BAD_HOST');
rejects(()=>import_profiles({content:raw,server_port:0}),'BAD_PORT');
rejects(()=>import_profiles({content:raw,protocol_hint:'wireguard'}),'IMPORT_PROTOCOL_MISMATCH');
let restored=restore_catalog({format:'gale-catalog',version:1,store:{profiles:{[p.id]:p},sources:{}}});
check(restored.profiles[p.id].model.endpoint.host=='new.example.com'&&restored.profiles[p.id].openvpn_auth.password=='fixture-password','BACKUP_OVPN');
if(stat('/usr/share/gale/managed/sing-box/1.14.4/receipt.json')){
 let inline=replace(raw,'auth-user-pass\n','auth-user-pass\n<auth-user-pass>\nold-user\nold-password\n</auth-user-pass>\n');
 let v=import_profiles({content:inline,username:'new-user',password:'new-password'}).profiles[0],config=openvpn_config(v);
 check(config.config.endpoints[0].username=='new-user'&&config.config.endpoints[0].password=='new-password','EXPLICIT_AUTH_PRECEDENCE');
 let noDirective=replace(raw,'auth-user-pass\n','');v=import_profiles({content:noDirective,username:'user',password:'password'}).profiles[0];config=openvpn_config(v);check(config.config.endpoints[0].username=='user','AUTH_WITHOUT_DIRECTIVE');
}
for(let protocol in ['ikev2','sstp','anyconnect']){
 let doc={gale_manual:1,protocol:protocol,name:'Fixture',server:'vpn.example.com',port:protocol=='ikev2'?500:443,username:'test-user',password:'test-password',auth_method:protocol=='ikev2'?'eap':'password'};
 let profile=import_profiles({content:sprintf('%J',doc)}).profiles[0];check(metadata(profile).connection_supported===false&&profile.native_status=='unsupported','DETAILS_ONLY_'+protocol);
 check(!exists(metadata(profile),'password')&&!exists(metadata(profile),'username'),'PRIVACY_'+protocol);
 rejects(()=>core_config(profile,{}),'CONNECTION_ADAPTER_NOT_AVAILABLE');
 let backup=restore_catalog({format:'gale-catalog',version:1,store:{profiles:{[profile.id]:profile},sources:{}}});check(backup.profiles[profile.id].model.protocol==protocol,'BACKUP_'+protocol);
}
rejects(()=>import_profiles({content:sprintf('%J',{gale_manual:1,protocol:'sstp',name:'Bad',server:'vpn.example.com',port:0,username:'x',password:'x'})}),'BAD_PORT');
print(sprintf('IMPORT_TESTS_PASSED=%d\n',count));
