import {readfile,writefile,rename,open} from 'fs';
import {external_requirements,external_protocol} from '/usr/share/gale/lib/external-vpn.uc';
let protocol=ARGV[0];if(!external_protocol(protocol))exit(1);
let guard=open('/tmp/gale-adapters/install.lock','a',0o600);if(!guard||!guard.lock('xn'))exit(1);
function save(state,error){writefile('/tmp/gale-adapters/job.new',sprintf('%J',{protocol:protocol,state:state,error:error||null,updated_at:time()}));rename('/tmp/gale-adapters/job.new','/tmp/gale-adapters/job.json');}
save('installing');
let code=system(['/usr/share/gale/adapter-packages',protocol],900000);
save(code==0&&!length(external_requirements(protocol))?'ready':'failed',code==0?length(external_requirements(protocol))?'ADAPTER_DEPENDENCIES_INCOMPLETE':null:'ADAPTER_PACKAGE_INSTALL_FAILED');
