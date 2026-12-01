import {readfile,writefile,chmod,mkdir,stat} from 'fs';
import {external_plan,external_requirements,external_route_conflict} from '/usr/share/gale/lib/external-vpn.uc';
if(ARGV[0]=='routes'){if(external_route_conflict(json(readfile('/dev/stdin'))))die('EXTERNAL_BRIDGE_ROUTE_CONFLICT');exit(0);}
let config=json(readfile(ARGV[0])),port=config.inbounds?.[0]?.listen_port,slot=port==17890?0:port==17891?3:port-17900;
let dir='/tmp/gale-external-'+slot,plan=external_plan(config,dir),missing=external_requirements(plan.protocol);
if(length(missing))die('EXTERNAL_DEPENDENCIES_MISSING');
if(ARGV[1]=='check'){print('EXTERNAL_CONFIGURATION_OK\n');exit(0);}
if(!stat(dir))mkdir(dir);chmod(dir,0o700);
for(let name,body in plan.files){if(writefile(dir+'/'+name,body)==null)die('EXTERNAL_WRITE_FAILED');chmod(dir+'/'+name,0o600);}
if(plan.protocol=='ikev2'){
 if(!stat(dir+'/x509ca'))mkdir(dir+'/x509ca');chmod(dir+'/x509ca',0o700);
 let bundle=plan.files['ca.pem']||readfile('/etc/ssl/certs/ca-certificates.crt'),n=0;
 for(let pem in split(bundle||'','-----END CERTIFICATE-----'))if(index(pem,'-----BEGIN CERTIFICATE-----')>=0){let path=dir+'/x509ca/ca-'+(n++)+'.pem';writefile(path,trim(pem)+'\n-----END CERTIFICATE-----\n');chmod(path,0o600);}
}
for(let name in ['local','remote','peer','protocol','port'])writefile(dir+'/'+name,''+plan[name]+'\n');
print(slot+'\n');
