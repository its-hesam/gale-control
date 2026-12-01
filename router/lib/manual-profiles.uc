export function manual_model(doc){
 if(doc.gale_manual!=1||!(doc.protocol in ['ikev2','sstp','anyconnect']))die('BAD_MANUAL_PROTOCOL');
 let host=doc.server,port=doc.port!=null?doc.port:(doc.protocol=='ikev2'?500:443);
 if(type(host)!='string'||length(host)>253||!(match(host,/^[a-zA-Z0-9][a-zA-Z0-9.-]*$/)||match(host,/^[a-fA-F0-9:]+$/)))die('BAD_HOST');
 if(type(port)!='int'||port<1||port>65535)die('BAD_PORT');
 let name=doc.name||uc(doc.protocol);if(type(name)!='string'||length(name)>160||match(name,/[[:cntrl:]]/))die('BAD_SERVER_NAME');
 let method=doc.protocol=='ikev2'?(doc.auth_method||'eap'):'password';if(!(method in ['password','eap','psk']))die('BAD_AUTH_METHOD');
 let credentials={};
 for(let key in method=='psk'?['psk']:['username','password']){let value=doc[key];if(type(value)!='string'||!length(value)||length(value)>1024||match(value,/[[:cntrl:]]/))die('MANUAL_CREDENTIALS_REQUIRED');credentials[key]=value;}
 let parameters={auth_method:method};
 for(let key in ['remote_id','local_id','group','server_name'])if(doc[key]){if(type(doc[key])!='string'||length(doc[key])>253||match(doc[key],/[[:cntrl:]]/))die('BAD_MANUAL_FIELD');parameters[key]=doc[key];}
 if(doc.ca_certificate){if(type(doc.ca_certificate)!='string'||length(doc.ca_certificate)>65536||!match(doc.ca_certificate,/-----BEGIN CERTIFICATE-----/))die('BAD_CA_CERTIFICATE');parameters.ca_certificate=doc.ca_certificate;}
 return {protocol:doc.protocol,name:name,endpoint:{host:lc(host),port:port},transport:doc.protocol=='ikev2'?'udp':'tcp',security:doc.protocol=='ikev2'?'ipsec':'tls',parameters:parameters,credentials:credentials};
};
