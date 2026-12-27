const RUBY = "https://cdn.jsdelivr.net/npm/@ruby/4.1-wasm-wasi@2.11.1/dist/ruby+stdlib.wasm";
const LIB = "../lib/";
const $ = id => document.getElementById(id);
const say = (text, bad = false) => { $("status").textContent = text; $("status").className = bad ? "bad" : ""; };
const get = async url => { const r = await fetch(url); if (!r.ok) throw new Error(`Could not load ${url} (${r.status})`); return r; };

const comment = cm => cm.toggleComment({ indent: true });
const editor = CodeMirror.fromTextArea($("code"), {
  mode: "ruby", lineNumbers: true, matchBrackets: true, autoCloseBrackets: true, tabSize: 2, indentUnit: 2,
  screenReaderLabel: "Song code",
  extraKeys: {
    "Cmd-/": comment, "Ctrl-/": comment, "Shift-Tab": "indentLess",
    Tab: cm => cm.execCommand(cm.somethingSelected() ? "indentMore" : "insertSoftTab"),
  },
});

// A song can be inside the link: browser/#code=play%20%3Ac4
const linkedSong = location.hash.startsWith("#code=") && decodeURIComponent(location.hash.slice(6));

let vm, audio, badLine;

function markMistake(line) {
  if (badLine) editor.removeLineClass(badLine, "background", "mistake");
  badLine = line && editor.addLineClass(line - 1, "background", "mistake");
}
editor.on("change", () => markMistake(null));

// negasonic.rb lists the engine's files, so the list lives in one place.
async function librarySources() {
  const list = await get(LIB + "negasonic.rb").then(r => r.text());
  const files = [...list.matchAll(/^require_relative "(.+)"/gm)].map(m => m[1]);
  return Promise.all(files.map(f => get(`${LIB}${f}.rb`).then(r => r.text())));
}

async function loadRuby() {
  const [module, files] = await Promise.all([
    WebAssembly.compileStreaming(get(window.RUBY_WASM || RUBY)),
    librarySources(),
  ]);
  ({ vm } = await window["ruby-wasm-wasi"].DefaultRubyVM(module));
  vm.eval(`require "js"; require "json"; require "did_you_mean"`); // desktop Ruby loads did_you_mean by itself
  files.forEach(source => vm.eval(source));
  vm.eval("ENGINE = Negasonic::Engine.new");
}

const ruby = code => JSON.parse(vm.eval(`JSON.generate(${code})`).toString());

async function startAudio() {
  const context = new AudioContext({ sampleRate: 44100, latencyHint: "interactive" });
  const [library, processor, wasm] = await Promise.all([
    get("../ext/js/sunvox.js").then(r => r.text()), get("audio.js").then(r => r.text()), get("../ext/js/sunvox.wasm").then(r => r.arrayBuffer()),
  ]);
  // The audio thread lacks two things SunVox's loader expects.
  const prelude = `globalThis.performance ??= { now: () => currentTime * 1000 };
globalThis.crypto ??= { getRandomValues: a => { for (let i = 0; i < a.length; i++) a[i] = Math.random() * 256; return a; } };\n`;
  const url = URL.createObjectURL(new Blob([prelude, library, "\n", processor], { type: "text/javascript" }));
  await context.audioWorklet.addModule(url);
  const node = new AudioWorkletNode(context, "sunvox", { numberOfInputs: 0, outputChannelCount: [2], processorOptions: { wasm } });
  await new Promise((resolve, reject) => {
    node.port.onmessage = e => { if (e.data.ready) resolve(); else { say("Audio error: " + e.data.error, true); reject(new Error(e.data.error)); } };
    node.onprocessorerror = () => reject(new Error("The audio thread stopped"));
  });
  const limiter = new DynamicsCompressorNode(context, { threshold: -6, ratio: 20, attack: 0.002, release: 0.1 });
  node.connect(limiter).connect(context.destination);

  // A worker's timer keeps running on time when the tab is in the background.
  const timer = new Worker(URL.createObjectURL(new Blob(["setInterval(() => postMessage(0), 50)"])));
  timer.onmessage = () => { const m = ruby(`ENGINE.tick(${context.currentTime})`); if (m.length) node.port.postMessage(m); };
  return { context, node, limiter };
}

async function run() {
  try {
    audio ??= startAudio();
    const { context, node } = await audio;
    await context.resume();
    window.songCode = editor.getValue();
    const result = ruby(`ENGINE.run(JS.global[:songCode].to_s, ${context.currentTime})`);
    markMistake(result.line);
    if (!result.ok) return say((result.line ? `Line ${result.line}: ` : "") + result.error, true);
    node.port.postMessage(result.messages);
    if (!linkedSong) localStorage.setItem("negasonic-song", window.songCode);
    say(result.instruments.length ? "Playing: " + result.instruments.join(", ") : "Nothing to play");
  } catch (e) { audio = undefined; say(e.message, true); console.error(e); }
}

async function stop() {
  if (!audio) return;
  (await audio).node.port.postMessage(ruby("ENGINE.stop"));
  say("Stopped");
}

$("run").onclick = run;
$("stop").onclick = stop;
document.addEventListener("keydown", e => {
  if (!e.metaKey && !e.ctrlKey) return;
  if (e.key === "Enter") { e.preventDefault(); run(); }
  if (e.key === ".") { e.preventDefault(); stop(); }
});

const loaded = Promise.all([loadRuby(), get("example.rb").then(r => r.text())]).then(([, example]) => {
  editor.setValue(linkedSong || localStorage.getItem("negasonic-song") || localStorage.getItem("supersonic-song") || example); // its old name
  editor.clearHistory();
  $("run").disabled = $("stop").disabled = false;
  say("Ready");
}).catch(e => { say(e.message, true); throw e; });
window.negasonic = { loaded, editor, run, stop, audio: () => audio };
