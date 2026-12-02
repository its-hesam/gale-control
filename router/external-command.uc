import {readfile} from 'fs';
let dir=ARGV[0];if(!match(dir,/^\/tmp\/gale-external-[0-3]$/))die('BAD_EXTERNAL_DIRECTORY');
let m=json(readfile(dir+'/model.json')),p=m.parameters,c=m.credentials;
if(m.protocol=='anyconnect'){
 let host=p.server_name||m.endpoint.host,args=['/usr/sbin/openconnect','--protocol=anyconnect','--no-dtls','--non-inter','--passwd-on-stdin','--interface=galevpn','--script=/usr/share/gale/external-link-up','--disable-ipv6','--reconnect-timeout=20','--user='+c.username,'--resolve='+host+':'+m.endpoint.ip];
 if(p.group)push(args,'--authgroup='+p.group);if(p.ca_certificate)push(args,'--cafile='+dir+'/ca.pem');
 push(args,'https://'+host+':'+m.endpoint.port);
 exit(system(args));
}
if(m.protocol=='sstp'){
 let host=p.server_name||m.endpoint.host;
 let args=['/usr/bin/sstpc','--tls-ext','--log-level','0','--ipparam','gale','--priv-user','root','--priv-group','root','--priv-dir',dir+'/run'];
 if(p.ca_certificate)push(args,'--ca-cert',dir+'/ca.pem');else push(args,'--ca-cert','/etc/ssl/certs/ca-certificates.crt');
 push(args,host+':'+m.endpoint.port,'file',dir+'/ppp.options');exit(system(['/usr/bin/env','LD_PRELOAD=/usr/share/gale/native/sstp-verify-host.so','GALE_SSTP_VERIFY_HOST='+host,...args]));
}
die('BAD_MANUAL_PROTOCOL');
