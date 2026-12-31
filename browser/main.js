import { guidesIn, pairAt } from "./blocks.js";
import { addBar, addRows, drawCard, makeCard } from "./punchcard.js";
import { placeSliders, showSliders } from "./sliders.js";
import { suggest } from "./suggestions.js";

const RUBY = "https://cdn.jsdelivr.net/npm/@ruby/4.1-wasm-wasi@2.11.1/dist/ruby+stdlib.wasm";
const LIB = "../lib/";
const $ = id => document.getElementById(id);
const say = (text, bad = false) => { $("status").textContent = text; $("status").className = bad ? "bad" : ""; };
// The browser may keep an old copy, even after Cmd+Shift+R. "no-cache" makes it ask whether there is a new one.
const get = async url => { const r = await fetch(url, { cache: "no-cache" }); if (!r.ok) throw new Error(`Could not load ${url} (${r.status})`); return r; };

const comment = cm => cm.toggleComment({ indent: true });
const editor = CodeMirror.fromTextArea($("code"), {
  mode: "ruby", lineNumbers: true, matchBrackets: true, autoCloseBrackets: true, tabSize: 2, indentUnit: 2,
  screenReaderLabel: "Song code",
  extraKeys: {
    "Cmd-/": comment, "Ctrl-/": comment, "Shift-Tab": "indentLess",
    Tab: cm => closeBlock(cm) || cm.execCommand(cm.somethingSelected() ? "indentMore" : "insertSoftTab"),
    Enter: newLine,
    "Ctrl-Space": () => showSuggestions(),
  },
});

// Enter or Tab after `do` adds its `end`, with the cursor in between. Ruby tells whether it is missing.
function closeBlock(cm) {
  const cursor = cm.getCursor(), line = cm.getLine(cursor.line), end = { line: cm.lastLine() + 1, ch: 0 };
  if (!words || cm.somethingSelected() || !line.trim() || line.slice(cursor.ch).trim()) return false;
  window.beforeCursor = cm.getRange({ line: 0, ch: 0 }, cursor);
  window.afterCursor = cm.getRange(cursor, end);
  if (!ruby("Negasonic::Editor::MissingEnd.new(JS.global[:beforeCursor].to_s, JS.global[:afterCursor].to_s).here?")) return false;
  const indent = line.match(/^\s*/)[0], inside = indent + " ".repeat(cm.getOption("indentUnit"));
  cm.operation(() => {
    cm.replaceRange(`\n${inside}\n${indent}end`, cursor, { line: cursor.line }, "closeBlock");
    cm.setCursor(cursor.line + 1, inside.length);
  });
  return true;
}
function newLine(cm) { closeBlock(cm) || cm.execCommand("newlineAndIndent"); }

// With the cursor on `do` or `end`, both light up. The editor only does it for brackets.
let pair = [];
editor.on("cursorActivity", cm => cm.operation(() => {
  pair.forEach(mark => mark.clear());
  const places = cm.somethingSelected() ? [] : pairAt(cm.getValue(), cm.indexFromPos(cm.getCursor())) ?? [];
  pair = places.map(([from, to]) => cm.markText(cm.posFromIndex(from), cm.posFromIndex(to), { className: "pair" }));
}));

// Thin lines along the indentation of blocks, as in Sonic Pi. They lie behind the text, and scroll with it.
let guides = [];
function drawGuides() {
  guides.forEach(guide => guide.line.remove());
  guides = guidesIn(editor.getValue()).map(({ column, from, to }) => {
    const line = Object.assign(document.createElement("div"), { className: "guide" });
    const { left } = editor.charCoords({ line: from - 1, ch: column }, "local"), top = editor.heightAtLine(from, "local"), bottom = editor.heightAtLine(to + 1, "local");
    Object.assign(line.style, { left: `${left}px`, top: `${top}px`, height: `${bottom - top}px` });
    return { from, line };
  });
  editor.getWrapperElement().querySelector(".CodeMirror-sizer").prepend(...guides.map(guide => guide.line));
}
function drawOverCode() { drawGuides(); placeSliders(editor); }
editor.on("changes", drawOverCode);
editor.on("refresh", drawOverCode);

// Suggests names and options while typing. `words` comes from Ruby, once.
let words;
function hints(cm) {
  const cursor = cm.getCursor(), before = cm.getRange({ line: 0, ch: 0 }, cursor);
  const { from, items, started } = suggest(before, words);
  const list = items.map(({ text, about = "" }) => ({
    text, hint: choose,
    render: row => { row.append(text.replace(/: .*/, ":")); row.append(Object.assign(document.createElement("small"), { textContent: about })); },
  }));
  return { list, started, from: { line: cursor.line, ch: cursor.ch - (before.length - from) }, to: cursor };
}
// After `reverb: {  }`, the cursor goes between the braces, where reverb's options come next.
function choose(cm, { from, to }, { text }) {
  cm.replaceRange(text, from, to, "complete");
  if (text.endsWith(": ")) setTimeout(showSuggestions); // the values, if they have names
  if (text.endsWith("{  }")) { cm.setCursor({ line: from.line, ch: from.ch + text.length - 2 }); setTimeout(showSuggestions); }
}
// Enter finishes a word that was started, or takes one chosen with the arrows. Otherwise it makes a new line.
function enter(cm, list) {
  if (list.data.started || list.moved) return list.pick();
  list.close(); newLine(cm);
}
const move = by => (_, list) => { list.moved = true; list.moveFocus(by); };
function showSuggestions() {
  if (!words) return;
  editor.showHint({ hint: hints, completeSingle: false, updateOnCursorActivity: false, extraKeys: { Enter: enter, Up: move(-1), Down: move(1) } });
}
// The list is made again for every key. The add-on would wait a frame, and lose an Enter pressed in between.
editor.on("cursorActivity", cm => cm.closeHint());
editor.on("changes", (cm, changes) => {
  // The editor adds () and {} by itself, without calling it input.
  const typed = changes.some(({ origin, text }) => ["+input", "+delete"].includes(origin) || (!origin && ["()", "{}"].includes(text.join(""))));
  if (typed) showSuggestions();
});

// The song is kept in the page's address, so copying the address shares it: browser/#code=play%20%3Ac4
const songInAddress = () => location.hash.startsWith("#code=") ? decodeURIComponent(location.hash.slice(6)) : null;
function putInAddress(song) {
  // Chat apps and Markdown cut links at some characters that encodeURIComponent leaves alone.
  const code = encodeURIComponent(song).replace(/[!'()*]/g, c => "%" + c.charCodeAt(0).toString(16).toUpperCase());
  history.replaceState(null, "", "#code=" + code);
}
// Songs used to be saved in the browser. This moves the last one to the address.
function moveSavedSong() {
  const keys = ["negasonic-song", "supersonic-song"], song = keys.map(key => localStorage.getItem(key)).find(Boolean);
  if (song) putInAddress(song);
  keys.forEach(key => localStorage.removeItem(key));
}

let vm, audio, badLine, playing = false, playedSong;

function setPlaying(value) {
  playing = value;
  $("toggle").classList.toggle("playing", playing);
  $("toggle").ariaLabel = playing ? "Stop" : "Play";
  $("toggle").title = playing ? "Stop (Ctrl, Alt or Cmd + .)" : "Play (Ctrl, Alt or Cmd + Enter)";
  offerUpdate();
}
// Update works whenever a song plays, and turns yellow when the code isn't what is playing.
function offerUpdate() {
  $("update").disabled = !playing;
  $("update").classList.toggle("changed", playing && editor.getValue() !== playedSong);
}

function markMistake(line) {
  if (badLine) editor.removeLineClass(badLine, "background", "mistake");
  badLine = line && editor.addLineClass(line - 1, "background", "mistake");
}
editor.on("change", () => { markMistake(null); offerUpdate(); });

// Like Strudel, the whole song lights up for a moment when its code is loaded.
function flash() {
  const mark = editor.markText({ line: 0, ch: 0 }, { line: editor.lineCount(), ch: 0 }, { className: "flash" });
  setTimeout(() => mark.clear(), 200);
}

// The code behind the notes gets invisible marks, which move along when the song is edited. While a
// note sounds, or a rest has its turn, the text of its marks is underlined. Cycles with expand or every turn purple when they start over, and fade.
let marks = [], places = [], notes = []; // `places` are the marks of the song as it was last run
const underlined = new Map();
const FADE = 0.6; // seconds that a long cycle takes to fade after it starts over
const markText = (from, to, options) => editor.markText({ line: from[0], ch: from[1] }, { line: to[0], ch: to[1] }, options);

function markPlaces(ranges) {
  const used = new Set(notes.flatMap(note => note.marks));
  marks.filter(mark => !used.has(mark)).forEach(mark => mark.clear());
  places = ranges.map(([from, to]) => markText(from, to));
  marks = [...marks.filter(mark => used.has(mark)), ...places];
}
function followNotes(messages) {
  messages.forEach(({ do: kind, at, off = at + FADE, written, track, note }) => {
    if (kind === "change") notes = notes.filter(note => note.at < at);
    if (written) notes.push({ kind, at, off, track, note, marks: written.map(number => places[number]) });
  });
}
// To the audio thread and the editor. The rests, the cycles that start over and the bars of the punchcards are only for the editor.
function send(messages, node) {
  if (messages.length) node.port.postMessage(messages.filter(one => !["start", "rest", "bar"].includes(one.do)));
  followNotes(messages);
  messages.filter(one => one.do === "bar").forEach(bar => {
    const card = cards[bar.card];
    addBar(card, bar);
    if (addRows(card, bar.notes)) { card.widget.changed(); drawOverCode(); }
  });
}
function underline(mark, kind) {
  const text = mark.find();
  if (!text) return;
  const start = editor.indexFromPos(text.from), code = editor.getRange(text.from, text.to);
  const markAll = (pattern, className) => [...code.matchAll(pattern)].map(({ 0: found, index }) =>
    editor.markText(editor.posFromIndex(start + index), editor.posFromIndex(start + index + found.length), { className }));
  // The editor's colours leave brackets out, so they need marks of their own to be underlined.
  const lines = [...markAll(/[^]+/g, kind === "start" ? "start" : "sounding"), ...markAll(/[()[\]{}]/g, "bracket")];
  if (kind === "start") lines.push(...guides.filter(guide => guide.from === text.to.line + 1).map(glow));
  underlined.set(mark, lines);
}
// The line along the block of a cycle that starts over.
function glow({ line }) {
  line.classList.add("start");
  return { clear: () => line.classList.remove("start") };
}
function underlineNotes(now) {
  notes = notes.filter(note => now < note.off);
  const sounding = new Map(notes.filter(note => note.at <= now).flatMap(({ kind, marks }) => marks.map(mark => [mark, kind])));
  const start = notes.findLast(note => note.kind === "start" && note.at <= now);
  if (start) editor.getWrapperElement().style.setProperty("--fade", `${100 * (1 - (now - start.at) / FADE)}%`);
  editor.operation(() => {
    underlined.forEach((lines, mark) => { if (!sounding.has(mark)) { lines.forEach(line => line.clear()); underlined.delete(mark); } });
    sounding.forEach((kind, mark) => { if (!underlined.has(mark)) underline(mark, kind); });
  });
}

// The punchcards of the song that plays, each one under its cycle or synth.
let song, cards = [], place = 0; // `place` is where the song is, in bars. It stays there after a stop
function showPunchcards({ start, bar, cards: wanted }) {
  song = { start, bar };
  cards.forEach(card => card.widget.clear());
  cards = wanted.map(({ line, notes }) => {
    const card = makeCard(notes);
    return { ...card, widget: editor.addLineWidget(line, card.canvas) };
  });
}
function drawPunchcards(now) {
  if (playing) place = (now - song.start) / song.bar;
  const sounding = notes.filter(({ kind, at }) => kind === "note" && at <= now);
  cards.forEach(card => drawCard(card, place, sounding));
}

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
  words = ruby("Negasonic::Editor::Words.new.to_h");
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
  timer.onmessage = () => send(ruby(`ENGINE.tick(${context.currentTime})`), node);
  const draw = () => { const now = context.currentTime - (context.outputLatency || 0); underlineNotes(now); drawPunchcards(now); requestAnimationFrame(draw); };
  draw();
  return { context, node, limiter };
}

// Plays the song that is written, and says whether it could. `again` is for a slider that moved: the random notes stay.
async function load(again) {
  try {
    audio ??= startAudio();
    const { context, node } = await audio;
    await context.resume();
    window.songCode = editor.getValue();
    if (!again) putInAddress(window.songCode);
    // Ruby asks for the time once it has read the song. In some browsers currentTime waits for it to finish, so this counts by itself.
    const asked = context.currentTime, began = performance.now();
    window.songTime = () => asked + (performance.now() - began) / 1000;
    const result = ruby(`ENGINE.run(JS.global[:songCode].to_s, again: ${again}) { JS.global.songTime.to_f }`);
    markMistake(result.line);
    if (!result.ok) return void say((result.line ? `Line ${result.line}: ` : "") + result.error, true);
    // All at once, which is faster.
    editor.operation(() => { markPlaces(result.places); showPunchcards(result.punchcard); showSliders(editor, result.sliders, again, sliderMoved); });
    drawOverCode(); // the punchcards move the lines
    send(result.messages, node);
    playedSong = window.songCode;
    setPlaying(true);
    say(result.silent ? "Nothing to play" : "");
    return true;
  } catch (e) { audio = undefined; say(e.message, true); console.error(e); }
}
async function run() {
  editor.closeHint();
  if (await load(false)) flash();
}

// While a slider moves, the song changes every so often, because each number would be too much.
let moved = false, changing = false;
async function sliderMoved() {
  moved = true;
  if (changing) return;
  changing = true;
  while (moved) {
    moved = false;
    await new Promise(done => setTimeout(done, 100));
    if (playing) await load(true);
  }
  changing = false;
  putInAddress(editor.getValue()); // some browsers complain if it changes too often
}

async function stop() {
  if (!audio) return;
  const { context, node } = await audio;
  node.port.postMessage(ruby(`ENGINE.stop(${context.currentTime})`));
  underlineNotes(Infinity);
  setPlaying(false);
  say("");
}

$("toggle").onclick = () => playing ? stop() : run();
$("update").onclick = run;
document.addEventListener("keydown", e => {
  if (!e.metaKey && !e.ctrlKey && !e.altKey) return;
  if (e.key === "Enter") { e.preventDefault(); run(); }
  // Alt+. types another character on a Mac, but it's the same key.
  if (e.key === "." || e.code === "Period") { e.preventDefault(); stop(); }
});

// Opening another song's link in the same tab doesn't reload the page.
window.addEventListener("hashchange", () => { if (songInAddress()) editor.setValue(songInAddress()); });

const loaded = Promise.all([loadRuby(), get("example.rb").then(r => r.text())]).then(([, example]) => {
  if (!songInAddress()) moveSavedSong();
  editor.setValue(songInAddress() || example);
  editor.clearHistory();
  $("toggle").disabled = false;
  say("");
}).catch(e => { say(e.message, true); throw e; });
window.negasonic = { loaded, editor, run, stop, audio: () => audio };
