const state=()=>$("status").textContent||$("toggle").ariaLabel; const wait=ms=>new Promise(r=>setTimeout(r,ms)), $=id=>document.getElementById(id), log={}; const post=(u,b)=>fetch(u,{method:"POST",body:b});
addEventListener("unhandledrejection",e=>post("/error",String(e.reason?.stack||e.reason)));
(async()=>{try{
  while(!window.negasonic)await wait(20); await negasonic.loaded; log.loadMs=Math.round(performance.now());
  const play=async c=>{if(c!==null)negasonic.editor.setValue(c); negasonic.run(); await wait(80); return state()};
  log.example=await play(null); await wait(200); const {context:x,node,limiter}=await negasonic.audio(); while(x.state!=="running")await wait(20);
  await x.audioWorklet.addModule("/tap.js"); const tap=new AudioWorkletNode(x,"tap",{channelCount:1,channelCountMode:"explicit"}); node.connect(tap); tap.connect(x.destination);
  const rec=[]; tap.port.onmessage=e=>rec.push(e.data); const marks=[]; const mark=n=>marks.push([n,x.currentTime]);
  await wait(300); log.example=state(); mark("example"); await wait(5000);
  $("toggle").click(); mark("ringing"); await wait(3300); mark("stopped"); await wait(500); 
  const kick="bpm 120\nsynth(:drums) { 4.times { play :kick } }\n";
  const ed=negasonic.editor; ed.setValue(kick); ed.execCommand("selectAll"); const key=()=>ed.getInputField().dispatchEvent(new KeyboardEvent("keydown",{key:"/",keyCode:191,metaKey:true,bubbles:true,cancelable:true})); key(); log.commented=ed.getValue(); key(); log.uncommented=ed.getValue()===kick;
  log.kick=await play(kick); mark("kick"); await wait(6000);
  log.mistake=await play(kick+"playy 60"); mark("mistake"); await wait(3000); const e=performance.now()+300; while(performance.now()<e); await wait(1000);
  log.syntax=await play(kick+"//play :e2"); log.markedLine=document.querySelector(".mistake")?.parentNode.querySelector(".CodeMirror-linenumber")?.textContent;
  log.live=await play(kick+"fx(:reverb, wet: 200) { synth(:fm) { play :c4 } }"); mark("live"); await wait(3500);
  log.manyDots=await play("play(:c4, :e4)"+".every(cycle: 2).plus(0)".repeat(100)); await wait(1000); // one level deeper for each, which Ruby has little room for here
  log.control=await play(kick+"fx(:reverb, wet: 20) { synth(:fm) { play :c4 } }"); mark("control"); await wait(2500);
  const fx="amplifier compressor dc_blocker delay distortion echo eq filter filter_pro flanger lfo pitch_shifter reverb vibrato vocal_filter wave_shaper".split(" "), sy="analog_generator fm fmx generator kicker spectra_voice".split(" ");
  log.everything=await play(fx.map((f,i)=>`fx(:${f}) { synth(:${sy[i%6]}, volume: 20) { play ${sy[i%6]==="kicker"?40:60} } }`).join("\n")); mark("everything"); await wait(3000); log.everythingAfter=state();
  $("toggle").click(); await wait(300); mark("end");
  const f0=rec[0][0],len=rec.at(-1)[0]+128-f0,out=new Float32Array(len); let gaps=0; rec.forEach((r,i)=>{if(i&&r[0]!==rec[i-1][0]+128)gaps++; if(r[1][0])out.set(r[1][0],r[0]-f0)});
  log.gaps=gaps; log.marks=marks.map(([n,t])=>[n,Math.round(t*44100)-f0]); await post("/result?d="+encodeURIComponent(JSON.stringify(log)),out);
}catch(e){post("/error",String(e.stack||e)+" | status: "+$("status").textContent)}})();
