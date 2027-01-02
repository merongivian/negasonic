// Plays songs in a real, muted Chrome window (Mac only) and measures the sound. Takes about 30 seconds.
//   node test/browser/chrome/check.mjs
// Look for: no PAGE ERROR, a "Did you mean?" in the mistake, manyDots and phrases "Stop" like the others, markedLine 3, silence after stop 0.0000, and kicks about 500 ms apart.
import http from "http"; import os from "os"; import { fileURLToPath } from "url"; import fs from "fs"; import path from "path"; import { spawn } from "child_process";
const HERE=fileURLToPath(new URL(".",import.meta.url)),P=path.join(HERE,"../../.."),PROFILE=fs.mkdtempSync(path.join(os.tmpdir(),"negasonic-chrome-")),T={html:"text/html",js:"text/javascript",mjs:"text/javascript",wasm:"application/wasm",rb:"text/plain"}; let chrome;
// Chrome's temporary profile takes about 50 MB, so it is deleted once Chrome has closed.
const end=c=>setTimeout(()=>{chrome.on("exit",()=>{fs.rmSync(PROFILE,{recursive:true,force:true,maxRetries:9,retryDelay:100});process.exit(c)});chrome.kill()},500);
const srv=http.createServer((q,r)=>{const u=new URL(q.url,"http://x"),p=u.pathname;
 if(q.method==="POST"){const b=[];q.on("data",d=>b.push(d)).on("end",()=>{r.end();const d=Buffer.concat(b);if(p==="/error"){console.log("PAGE ERROR:",d.toString().slice(0,1500));return end(1)}report(JSON.parse(u.searchParams.get("d")),new Float32Array(new Uint8Array(d).buffer));end(0)});return}
 const f=p==="/harness.js"||p==="/tap.js"?path.join(HERE,p):path.join(P,path.normalize(p)); if(!/^\/(browser|ext\/js|lib)\//.test(p)&&!/^\/(harness|tap)\.js$/.test(p)||!fs.existsSync(f)){r.writeHead(404);return r.end()}
 r.writeHead(200,{"content-type":T[f.split(".").pop()]||"text/plain"}); if(p.endsWith("index.html"))return r.end(fs.readFileSync(f,"utf8")+'<script type=module src=/harness.js></script>'); fs.createReadStream(f).pipe(r)});
function report(l,a){const m=Object.fromEntries(l.marks); console.log(JSON.stringify(l,null,1)); const rms=(s,e)=>{let t=0;for(let i=s;i<e;i++)t+=a[i]*a[i];return Math.sqrt(t/(e-s)).toFixed(4)};
 const n=l.marks.map(x=>x[0]); l.marks.slice(0,-1).forEach(([k,s],i)=>console.log(k.padEnd(11),"loudness",rms(s,l.marks[i+1][1])));
 console.log("silence after stop:",rms(m.stopped,m.stopped+15000)); let pk=0;for(const v of a)pk=Math.max(pk,Math.abs(v));console.log("peak before limiter",pk.toFixed(2));
 const on=[];let quiet=9999;for(let i=m.kick;i<m.live;i++){if(Math.abs(a[i])>.02){if(quiet>6000)on.push(i);quiet=0}else quiet++} const d=on.slice(1).map((x,i)=>(x-on[i])/44.1);
 console.log("kicks through mistake and frozen page:",on.length,"gap ms min/max",Math.min(...d).toFixed(1),Math.max(...d).toFixed(1),"total error ms",((on.at(-1)-on[0])/44.1-500*(on.length-1)).toFixed(2))}
srv.listen(0,"127.0.0.1",()=>{chrome=spawn("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",[`--user-data-dir=${PROFILE}`,"--no-first-run","--no-default-browser-check","--mute-audio","--autoplay-policy=no-user-gesture-required",`http://127.0.0.1:${srv.address().port}/browser/index.html`],{stdio:"ignore"})}); setTimeout(()=>{console.log("timed out");end(1)},65000);
