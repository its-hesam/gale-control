import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
test('shipped SSTP TLS guard matches its source and ARM musl build',()=>{
 const prefix='router/native/sstp-verify-host.',meta=JSON.parse(readFileSync(prefix+'json'));
 const binary=readFileSync(prefix+'so');
 const sha=data=>createHash('sha256').update(data).digest('hex');
 assert.equal(sha(readFileSync(prefix+'c')),meta.source_sha256,'rebuild guard after source changes');
 assert.equal(sha(binary),meta.binary_sha256);
 assert.equal(binary.toString('hex',0,7),'7f454c46010101');
 assert.equal(binary.readUInt16LE(16),3,'shared object');
 assert.equal(binary.readUInt16LE(18),40,'ARM');
 assert.equal(binary.readUInt32LE(36)&0xff000000,0x05000000,'EABI5');
 assert.match(binary.toString('latin1'),/libc\.so/);
});
import {mkdtempSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join,resolve} from 'node:path';
import {spawn,execFileSync} from 'node:child_process';
import {createServer} from 'node:tls';
test('SSTP guard enforces actual TLS DNS/IP identity and CA trust', {skip:process.platform!=='linux'},async()=>{
 const dir=mkdtempSync(join(tmpdir(),'gale-sstp-'));
 let server;
 try{
  const library=join(dir,'guard.so'),cert=join(dir,'server.crt'),key=join(dir,'server.key');
  execFileSync('gcc',['-shared','-fPIC','-Os','-Wall','-Wextra','-Werror',resolve('router/native/sstp-verify-host.c'),'-o',library,'-ldl']);
  execFileSync('openssl',['req','-x509','-newkey','rsa:2048','-nodes','-days','1','-subj','/CN=good.gale.test','-addext','subjectAltName=DNS:good.gale.test,IP:127.0.0.1','-keyout',key,'-out',cert],{stdio:'ignore'});
  server=createServer({key:readFileSync(key),cert:readFileSync(cert)},socket=>socket.end('verified\n'));
  server.on('tlsClientError',()=>{});
  await new Promise(r=>server.listen(0,'127.0.0.1',r));
  async function connect(host,trust=true){
   const env={...process.env,LD_PRELOAD:library};delete env.GALE_SSTP_VERIFY_HOST;if(host!==undefined)env.GALE_SSTP_VERIFY_HOST=host;
   return await new Promise((resolve,reject)=>{
    // This one-payload fixture has no application shutdown protocol; EOF handling
    // does not bypass CA/name verification or the required decrypted payload.
    const args=['s_client','-connect','127.0.0.1:'+server.address().port,'-servername','good.gale.test','-brief','-ign_eof','-ignore_unexpected_eof',...(trust?['-CAfile',cert]:['-no-CAfile','-no-CApath','-no-CAstore'])];
    const child=spawn('openssl',args,{env,stdio:['pipe','pipe','pipe']});let output='';let timedOut=false;const timer=setTimeout(()=>{timedOut=true;child.kill('SIGKILL')},5000);
    child.stdout.on('data',b=>output+=b);child.stderr.on('data',b=>output+=b);child.on('error',reject);child.on('close',code=>{clearTimeout(timer);if(timedOut)reject(Error('TLS guard test timed out'));else resolve({code,output})});child.stdin.end();
   });
  }
  for(const host of ['good.gale.test','127.0.0.1']){const r=await connect(host);assert.equal(r.code,0,r.output);assert.match(r.output,/verified/);}
  for(const host of ['wrong.gale.test','127.0.0.2']){const r=await connect(host);assert.notEqual(r.code,0);assert.match(r.output,/certificate verification failed/);}
  const untrusted=await connect('good.gale.test',false);assert.notEqual(untrusted.code,0);assert.match(untrusted.output,/certificate verification failed/);
  for(const host of [undefined,'bad name'])assert.notEqual((await connect(host)).code,0);
 }finally{if(server)await new Promise(r=>server.close(r));rmSync(dir,{recursive:true,force:true});}
});
