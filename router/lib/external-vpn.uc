import {manual_model} from '/usr/share/gale/lib/manual-profiles.uc';
import {core_path} from '/usr/share/gale/lib/cores.uc';
import {stat,mkdtemp,writefile,unlink,rmdir} from 'fs';
export function external_protocol(protocol){return protocol in ['ikev2','sstp','anyconnect'];};
function quoted(value){return '"'+replace(replace(value,/\\/g,'\\\\'),/"/g,'\\"')+'"';}
export function external_config(profile){
 let model=json(sprintf('%J',profile.model));
 return {core:'external',binary:'/usr/share/gale/external-engine',config:{gale_external:1,model:model,inbounds:[]}};
};
export function external_requirements(protocol){
 if(!external_protocol(protocol))die('BAD_MANUAL_PROTOCOL');
 let files=['/usr/sbin/ip','/usr/sbin/nft','/usr/bin/unshare','/bin/mount','/usr/bin/flock'];
 // OpenWrt ip-full may be installed in /sbin.
 if(stat('/sbin/ip'))files[0]='/sbin/ip';
 if(protocol=='anyconnect')push(files,'/usr/sbin/openconnect');
 if(protocol=='sstp'){push(files,'/usr/bin/sstpc','/usr/bin/env','/usr/lib/libssl.so.3','/usr/share/gale/native/sstp-verify-host.so');push(files,'/usr/sbin/pppd');push(files,'/usr/lib/sstp-pppd-plugin.so');}
 if(protocol=='ikev2'){push(files,'/usr/lib/ipsec/charon');push(files,'/usr/sbin/swanctl');for(let plugin in ['openssl','kernel-netlink','socket-default','vici','updown','eap-identity','eap-mschapv2','md4','des'])push(files,'/usr/lib/ipsec/plugins/libstrongswan-'+plugin+'.so');}
 push(files,core_path('sing-box'));
 return filter(files,path=>!stat(path));
};
export function external_route_conflict(routes){
 let first=3323088128,last=first+15;
 for(let route in routes){
  if(!route.dst||route.dst=='default')continue;
  let parts=split(route.dst,'/'),octets=split(parts[0],'.'),bits=parts[1]==null?32:+parts[1];
  if(length(octets)!=4||bits<0||bits>32)die('BAD_ROUTE_SNAPSHOT');
  let ip=0;for(let octet in octets)ip=ip*256+(+octet);
  let size=1<<(32-bits),start=ip&~(size-1);
  if(start<=last&&start+size-1>=first)return true;
 }
 return false;
};
export function external_plan(config,dir){
 if(config.gale_external!=1||!external_protocol(config.model?.protocol))die('BAD_EXTERNAL_CONFIG');
 let m=config.model,p=m.parameters,c=m.credentials;
 // Revalidate the stored model using the public import contract before rendering files.
 manual_model({gale_manual:1,protocol:m.protocol,server:m.endpoint.host,port:m.endpoint.port,name:m.name,...p,...c});
 let inbound=config.inbounds?.[0],port=inbound?.listen_port;
 if(inbound?.listen!='127.0.0.1'||!(port in [17890,17891,17901,17902]))die('BAD_EXTERNAL_LISTENER');
 if(!match(dir,/^\/tmp\/gale-external-[0-3]$/))die('BAD_EXTERNAL_DIRECTORY');
 let slot=port==17890?0:port==17891?3:port-17900,base=slot*4;
 let local='198.18.77.'+(base+1),remote='198.18.77.'+(base+2),peer=m.endpoint.ip;
 if(type(peer)!='string'||!match(peer,/^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/))die('EXTERNAL_PINNED_IPV4_REQUIRED');
 let ns={log:{disabled:true},inbounds:[{type:'socks',tag:'in',listen:remote,listen_port:17892}],outbounds:[{type:'direct',tag:'vpn',bind_interface:'galevpn',inet4_bind_address:null}],route:{final:'vpn',default_domain_resolver:'remote'},dns:{servers:[{type:'udp',tag:'remote',server:'1.1.1.1',detour:'vpn'}],final:'remote'}};
 delete ns.outbounds[0].inet4_bind_address;
 let proxy={log:{disabled:true},inbounds:config.inbounds,outbounds:[{type:'socks',tag:'vpn',server:remote,server_port:17892,version:'5'}],route:{final:'vpn'}};
 let files={'proxy.json':sprintf('%J',proxy),'namespace.json':sprintf('%J',ns),'model.json':sprintf('%J',m),'password':(c.password||'')+'\n','ca.pem':p.ca_certificate||'', 'binary':core_path('sing-box')+'\n'};
 if(m.protocol=='sstp'){
  // Credentials are read by pppd from a root-only options file, never argv.
  files['ppp.options']='noauth\nnoipdefault\nnodefaultroute\nnodetach\nifname galevpn\nrefuse-eap\nrefuse-pap\nrefuse-chap\nrefuse-mschap\n'+
   'user '+quoted(c.username)+'\npassword '+quoted(c.password)+'\nip-up-script /usr/share/gale/external-link-up\nip-down-script /bin/true\n';
 }
 if(m.protocol=='ikev2'){
  let auth=p.auth_method,localid=p.local_id||c.username||m.endpoint.host,remoteid=p.remote_id||p.server_name||m.endpoint.host;
  let secret=auth=='psk'?'ike-gale { id = '+quoted(localid)+'\n secret = '+quoted(c.psk)+'\n }':'eap-gale { id = '+quoted(c.username)+'\n secret = '+quoted(c.password)+'\n }';
  files['swanctl.conf']='connections { gale { version = 2\n remote_addrs = '+peer+'\n remote_port = '+m.endpoint.port+'\n vips = 0.0.0.0\n encap = yes\n proposals = default\n local { auth = '+(auth=='psk'?'psk':'eap-mschapv2')+'\n id = '+quoted(localid)+'\n'+(auth=='psk'?'':'eap_id = '+quoted(c.username)+'\n')+'}\n remote { auth = '+(auth=='psk'?'psk':'pubkey')+'\n id = '+quoted(remoteid)+'\n }\n children { gale { local_ts = dynamic\n remote_ts = 0.0.0.0/0\n if_id_in = 42\n if_id_out = 42\n start_action = none\n dpd_action = restart\n updown = /usr/share/gale/external-link-up\n } }\n } }\n secrets { '+secret+' }\n';
  let plugins='md4 des openssl random nonce x509 revocation constraints pubkey pkcs1 pkcs8 pem socket-default kernel-netlink vici updown eap-identity eap-mschapv2';
  files['strongswan.conf']='charon { load_modular = no\n load = '+plugins+'\n install_routes = no\n plugins { vici { socket = unix://'+dir+'/run/charon.vici\n } }\n }\n';
 }
 return {slot:slot,local:local,remote:remote,peer:peer,protocol:m.protocol,port:m.endpoint.port,files:files};
};

export function validate_external(profile){
 let missing=external_requirements(profile.model.protocol),result={passed:false,missing:missing,core:'external',scope:'configuration_and_dependencies_only',provider_tested:false,handshake_tested:false};
 if(length(missing))return {...result,error:'EXTERNAL_DEPENDENCIES_MISSING'};
 let dir=mkdtemp('/tmp/gale-adapter-check-XXXXXX');if(!dir)die('NATIVE_TEMP_FAILED');
 try{
  let config=external_config(profile).config;config.model.endpoint.ip='1.1.1.1';config.inbounds=[{type:'socks',tag:'local',listen:'127.0.0.1',listen_port:17890}];
  let plan=external_plan(config,'/tmp/gale-external-0');
  for(let name in ['proxy.json','namespace.json']){
   if(writefile(dir+'/'+name,plan.files[name])==null)die('EXTERNAL_WRITE_FAILED');
   if(system(['/usr/share/gale/capture',dir+'/output',core_path('sing-box'),'check','-c',dir+'/'+name],5000)!=0)die('EXTERNAL_BRIDGE_SCHEMA_REJECTED');
  }
  result.passed=true;result.error=null;
 }catch(e){result.error=match(e.message||'',/^[A-Z0-9_]+$/)?e.message:'EXTERNAL_VALIDATION_FAILED';}
 for(let name in ['proxy.json','namespace.json','output'])unlink(dir+'/'+name);rmdir(dir);return result;
};
