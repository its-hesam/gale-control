import {extract_profiles} from '/usr/share/gale/lib/profiles.uc';
export function import_profiles(request){
 let result=extract_profiles(request.content);
 if(request.protocol_hint&&request.protocol_hint!='auto'){
  if(!(request.protocol_hint in ['wireguard','openvpn']))die('BAD_IMPORT_PROTOCOL');
  for(let p in result.profiles)if(p.model.protocol!=request.protocol_hint)die('IMPORT_PROTOCOL_MISMATCH');
 }
 let auth=!!request.username||!!request.password,override=!!request.server_override||request.server_port!=null;
 if((auth||override||request.name)&& (length(result.profiles)!=1||length(result.errors)))die('IMPORT_OPTIONS_REQUIRE_ONE_SERVER');
 if(!length(result.profiles))return result;
 let p=result.profiles[0];
 if(auth||override){if(p.model.protocol!='openvpn')die('OPENVPN_OPTIONS_ONLY');}
 if(override){
  let host=request.server_override||p.model.endpoint.host,port=request.server_port!=null?request.server_port:p.model.endpoint.port;
  if(type(host)!='string'||length(host)>253||!(match(host,/^[a-zA-Z0-9][a-zA-Z0-9.-]*$/)||match(host,/^[a-fA-F0-9:]+$/)))die('BAD_HOST');
  if(type(port)!='int'||port<1||port>65535)die('BAD_PORT');
  let lines=[],block=null,replaced=false;
  for(let line in split(p.original,/\r?\n/)){
   let t=trim(line);
   if(block){push(lines,line);if(t=='</'+block+'>')block=null;continue;}
   let start=match(t,/^<([a-z0-9-]+)>$/);if(start){block=start[1];push(lines,line);continue;}
   if(match(t,/^(--)?remote\s/)){if(!replaced){push(lines,'remote '+host+' '+port+' '+(p.model.parameters.remotes[0].protocol||p.model.transport));replaced=true;}continue;}
   push(lines,line);
  }
  if(!replaced)die('OPENVPN_REMOTE_REQUIRED');
  p=extract_profiles(join('\n',lines)).profiles[0];result.profiles=[p];
 }
 if(auth){for(let key in ['username','password'])if(type(request[key])!='string'||!length(request[key])||length(request[key])>1024||match(request[key],/[[:cntrl:]]/))die('BAD_OPENVPN_CREDENTIAL');p.openvpn_auth={username:request.username,password:request.password};}
 if(request.name){if(type(request.name)!='string'||!length(trim(request.name))||length(request.name)>160||match(request.name,/[[:cntrl:]]/))die('BAD_SERVER_NAME');p.display_name=trim(request.name);}
 for(let profile in result.profiles)if(profile.model.protocol in ['ikev2','sstp','anyconnect']){profile.native_status='unsupported';profile.native_error='CONNECTION_ADAPTER_NOT_AVAILABLE';}
 return result;
};
