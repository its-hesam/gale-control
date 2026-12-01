const labels={vless:'VLESS',vmess:'VMess',trojan:'Trojan',ss:'Shadowsocks',hy2:'Hysteria2',hysteria2:'Hysteria2',tuic:'TUIC',anytls:'AnyTLS',socks5:'SOCKS5',http:'HTTP',https:'HTTPS',ssh:'SSH'};
export function identifyConfiguration(value,depth=0){
 const text=value.trim();if(!text)return {kind:'empty',label:'Waiting for configuration',protocols:[],count:0};
 if(/^\s*\[Interface\]\s*$/mi.test(text))return {kind:'wireguard',label:'WireGuard configuration',protocols:['WireGuard'],count:1};
 if(/^\s*(?:client\s*$|remote\s+|<ca>)/mi.test(text))return {kind:'openvpn',label:'OpenVPN configuration',protocols:['OpenVPN'],count:1};
 if(/(?:^|\n)\s*proxies\s*:/m.test(text))return {kind:'clash',label:'Clash YAML',protocols:[],count:null};
 if(/^[{[]/.test(text)){try{const doc=JSON.parse(text);if(doc.gale_manual===1)return {kind:'manual',label:'Manual connection details',protocols:[doc.protocol],count:1};if(Array.isArray(doc)){const strings=doc.filter(x=>typeof x==='string');const kinds=[...new Set(strings.map(x=>labels[x.match(/^([a-z0-9]+):\/\//i)?.[1]?.toLowerCase()]).filter(Boolean))];return {kind:'json',label:'JSON configuration list',protocols:kinds,count:strings.length||null};}return {kind:'json',label:doc.proxies?'Clash JSON':doc.outbounds?'Core JSON':'JSON · checked on import',protocols:[],count:null};}catch{return {kind:'unknown',label:'Incomplete JSON · continue pasting',protocols:[],count:null};}}
 const links=[...text.matchAll(/(?:^|\n)\s*([a-z0-9]+):\/\//gi)];if(links.length)return {kind:'links',label:'Server links',protocols:[...new Set(links.map(m=>labels[m[1].toLowerCase()]||m[1].toUpperCase()))],count:links.length};
 if(!depth&&/^[A-Za-z0-9+/_=\s-]+$/.test(text)){try{let encoded=text.replace(/\s/g,'').replace(/-/g,'+').replace(/_/g,'/');while(encoded.length%4)encoded+='=';const decoded=new TextDecoder().decode(Uint8Array.from(atob(encoded),c=>c.charCodeAt(0)));const found=identifyConfiguration(decoded,1);if(!['unknown','empty'].includes(found.kind))return {...found,kind:'base64',label:'Base64 · '+found.label};}catch{}}
 return {kind:'unknown',label:'Format checked securely on import',protocols:[],count:null};
}
export function manualDocument(fields){
 if(!['ikev2','sstp','anyconnect'].includes(fields.protocol))throw Error('Choose a manual connection protocol.');
 const port=Number(fields.port|| (fields.protocol==='ikev2'?500:443));if(!Number.isInteger(port)||port<1||port>65535)throw Error('Enter a port between 1 and 65535.');
 const doc={gale_manual:1,protocol:fields.protocol,name:fields.name.trim()||fields.protocol.toUpperCase(),server:fields.server.trim(),port};
 if(!doc.server||/[\s/@?#]/.test(doc.server))throw Error('Enter a server hostname or IP without a URL, path or port.');
 if(fields.protocol==='ikev2')doc.auth_method=fields.authMethod||'eap';
 const keys=[...(doc.auth_method==='psk'?['psk']:['username','password']),'server_name','ca_certificate',...(fields.protocol==='ikev2'?['remote_id','local_id']:fields.protocol==='anyconnect'?['group']:[])];
 for(const key of keys)if(fields[key])doc[key]=fields[key];
 const auth=doc.auth_method==='psk'?['psk']:['username','password'];if(auth.some(key=>!doc[key]))throw Error('Complete the authentication fields.');
 return doc;
}
