// Runs browser/audio.js with the real SunVox, standing in for the browser's audio thread.
import test from "node:test"; import assert from "node:assert"; import fs from "node:fs"; import vm from "node:vm";
import { createRequire } from "node:module"; import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("../../", import.meta.url)), RATE = 44100;
let Processor; const messages = [];
Object.assign(globalThis, {
  require: createRequire(import.meta.url), __dirname: root + "ext/js", __filename: root + "ext/js/sunvox.js",
  sampleRate: RATE, currentTime: 0, currentFrame: 0, registerProcessor: (_, c) => { Processor = c; },
  AudioWorkletProcessor: class { port = { postMessage: m => messages.push(m) }; },
});
vm.runInThisContext(fs.readFileSync(root + "ext/js/sunvox.js", "utf8") + "\n" + fs.readFileSync(root + "browser/audio.js", "utf8"));

async function start() {
  messages.length = 0; globalThis.currentTime = globalThis.currentFrame = 0;
  const p = new Processor({ processorOptions: { wasm: fs.readFileSync(root + "ext/js/sunvox.wasm") } });
  while (!messages.length) await new Promise(r => setTimeout(r, 5));
  assert.deepEqual(messages.shift(), { ready: true });
  const skip = blocks => { globalThis.currentFrame += 128 * blocks; globalThis.currentTime = currentFrame / RATE; };
  const play = seconds => {
    const blocks = Math.round(seconds * RATE / 128), out = new Float32Array(blocks * 128);
    for (let i = 0; i < blocks; i++) { const left = new Float32Array(128); p.process([], [[left, new Float32Array(128)]]); out.set(left, i * 128); skip(1); }
    assert.deepEqual(messages, []);
    return out;
  };
  return { p, play, skip, send: (...m) => p.port.onmessage({ data: m }) };
}
const loudness = a => Math.sqrt(a.reduce((s, x) => s + x * x, 0) / a.length);
const add = (id, type, values = [], to = null) => ({ do: "add", id, type, values, to });
const organ = id => add(id, "Analog generator");
const drum = add(1, "DrumSynth");
const note = (at, extra) => ({ do: "note", id: 1, track: 0, note: 25, vel: 129, at, off: at + 0.2, ...extra });
const firstSound = a => a.findIndex(x => Math.abs(x) > 0.02) / RATE;

test("plays a note at its time", async () => {
  const { play, send } = await start(); send(drum, note(0.5));
  assert.ok(Math.abs(firstSound(play(1)) - 0.5) < 0.006);
});

test("stays on time after the browser skips audio", async () => {
  const { play, skip, send } = await start(); send(drum, note(1.0));
  play(0.3); skip(40); const from = currentTime;
  assert.ok(Math.abs(from + firstSound(play(1)) - 1.0) < 0.006);
});

test("applies settings when adding and when changing", async () => {
  const { p, play, send } = await start(); send(add(2, "Reverb", [[1, 90], [8, 40]]), add(1, "Analog generator", [["volume", 99], [0, 33], [1, 4]], 2)); play(0.1);
  const read = (id, control, part = "module") => p.sv._sv_get_module_ctl_value(0, p.blocks.get(id)[part], control, 2);
  assert.deepEqual([read(1, 0), read(1, 1), read(1, 0, "amplifier"), read(2, 1), read(2, 8)], [33, 4, 99, 90, 40]);
  send({ do: "control", id: 2, control: 1, value: 200, at: 0.3 }, { do: "control", id: 1, control: "volume", value: 50, at: 0.3 });
  play(0.1); assert.equal(read(2, 1), 90); play(0.2); assert.deepEqual([read(2, 1), read(1, 0, "amplifier")], [200, 50]);
});

test("ends notes", async () => {
  const { play, send } = await start(); send(organ(1), note(0.1, { note: 49 }));
  play(0.15); assert.ok(loudness(play(0.1)) > 0.01); play(0.2); assert.ok(loudness(play(0.2)) < 0.001);
});

// Reading a big song can take longer than the engine expects.
test("a change that arrives late ends the notes that started after it", async () => {
  const { play, send } = await start(); send(organ(1), note(0.1, { note: 49, off: 9 }), note(0.3, { note: 53, off: 9 })); play(0.4);
  send({ do: "change", at: 0.2 }); play(0.1); assert.deepEqual(heard(play(0.4)), [true, false]);
});

// How loud one pitch is. These are the pitches of the organ's notes 49 and 53.
const LOW = 523.25, HIGH = 659.26;
function pitch(sound, frequency) {
  const part = wave => sound.reduce((sum, x, i) => sum + x * wave(2 * Math.PI * frequency * i / RATE), 0) / sound.length;
  return Math.hypot(part(Math.cos), part(Math.sin));
}
const heard = sound => [LOW, HIGH].map(frequency => pitch(sound, frequency) > 0.005);
const low = extra => note(0.1, { note: 49, off: 1.1, ...extra }), high = extra => note(0.5, { note: 53, off: 1.5, ...extra });

test("a long note goes on under the next one of its cycle", async () => {
  for (const id of [1, 2]) {
    const { play, send } = await start(); send(organ(1), organ(2), low(), high({ id })); play(0.2);
    assert.deepEqual(heard(play(0.2)), [true, false]); play(0.2); assert.deepEqual(heard(play(0.4)), [true, true]);
    play(0.2); assert.deepEqual(heard(play(0.2)), [false, true]); play(0.2); assert.ok(loudness(play(0.2)) < 0.001);
  }
});

test("a note between two keys sounds there, and ends", async () => {
  const { play, send } = await start(); send(organ(1), note(0.1, { note: 50.5, off: 0.6 })); play(0.2);
  const sound = play(0.2), [lower, exact, higher] = [50, 50.5, 51].map(key => pitch(sound, LOW * 2 ** ((key - 49) / 12)));
  assert.ok(exact > 5 * lower && exact > 5 * higher); play(0.3); assert.ok(loudness(play(0.2)) < 0.001);
});

test("a note that ends just after the next one starts doesn't cut it", async () => {
  const { play, send } = await start(); send(organ(1), low({ off: 0.5 + 1e-15 }), high()); play(0.7);
  assert.deepEqual(heard(play(0.5)), [false, true]); play(0.4); assert.ok(loudness(play(0.2)) < 0.001);
});

test("stop ends notes that overlap", async () => {
  const { play, send } = await start(); send(organ(1), low({ off: 9 }), high({ off: 9 })); play(0.8);
  send({ do: "stop" }); play(0.1); assert.ok(loudness(play(0.5)) < 0.001);
  send(low({ at: 1.6, off: 1.9 })); play(0.3); assert.deepEqual(heard(play(0.15)), [true, false]);
});

test("with more notes than SunVox can play, the newest ones sound, and all of them end", async () => {
  const many = Array.from({ length: 40 }, (_, i) => note(0.1 + i / 100, { note: 49, off: 2 }));
  const { play, send } = await start(); send(organ(1), ...many, high({ at: 0.6 })); play(0.8);
  assert.ok(pitch(play(0.4), HIGH) > 0.005); play(1); assert.ok(loudness(play(0.3)) < 0.001);
});

test("a note whose synth is gone makes room for others", async () => {
  const { p, play, send } = await start(); send(organ(1), low(), { do: "release", id: 1, at: 0.3, fade: 0.1 }); play(1.3);
  assert.equal(p.blocks.size, 0); assert.ok(p.tracks.every(track => !track.note));
});

test("stop ends the notes at once, including notes not played yet", async () => {
  const { play, send } = await start(); send(organ(1), note(0.1, { note: 49, off: 9 }), note(1, { note: 49 })); play(0.3);
  assert.ok(loudness(play(0.1)) > 0.01); send({ do: "stop" }); play(0.1); assert.ok(loudness(play(2)) < 0.001);
});

test("a change forgets the notes to come, and lets the ones that sound finish", async () => {
  const { play, send } = await start(); send(organ(1), note(0.1, { note: 49, off: 1.5 }), note(2, { note: 49, off: 2.5 }), note(3, { note: 49, off: 9 })); play(0.5);
  send({ do: "change", at: 0.6 }, note(3.5, { note: 49, off: 4, track: 1 }));
  play(0.5); assert.ok(loudness(play(0.4)) > 0.01); play(0.3); assert.ok(loudness(play(1.7)) < 0.001); play(0.2); assert.ok(loudness(play(0.3)) > 0.01);
});

const echo = add(2, "Echo", [[1, 200], [2, 250], [3, 64]]);
const intoEcho = add(1, "Analog generator", [], 2);
const release = (id, at, fade) => ({ do: "release", id, at, fade });

test("the effects ring out after stop, and end smoothly", async () => {
  const { p, play, send } = await start(); send(echo, intoEcho, note(0.1, { note: 49, off: 9 })); play(1);
  send({ do: "stop" }, release(2, currentTime, 1), release(1, currentTime, 1)); play(0.1);
  const parts = [0, 1, 2, 3].map(() => loudness(play(0.2)));
  assert.ok(parts[0] > 0.005, `starts at ${parts[0]}`);
  parts.slice(1).forEach((part, i) => assert.ok(part < parts[i], `not quieter: ${parts}`));
  play(0.05); assert.ok(loudness(play(0.05)) < 0.001); play(0.05); assert.equal(p.blocks.size, 0);
});

test("a block inside another one that is released doesn't fade twice", async () => {
  const tail = async inside => {
    const { play, send } = await start(); send(echo, intoEcho, note(0.1, { note: 49, off: 9 })); play(0.5);
    send(release(2, currentTime, 1), ...(inside ? [release(1, currentTime, 1)] : [])); play(0.4); return loudness(play(0.1));
  };
  assert.ok(Math.abs(await tail(true) / await tail(false) - 1) < 0.01);
});

test("a song started right after stop plays on time and at full volume", async () => {
  const { play, send } = await start(); send(organ(1), note(0.1, { note: 49, off: 9 })); play(0.5);
  const full = loudness(play(0.3)); send({ do: "stop" }, organ(2), note(1.1, { id: 2, note: 49, off: 9 }));
  play(0.1); assert.ok(loudness(play(0.15)) < 0.001); play(0.1); assert.ok(Math.abs(loudness(play(0.3)) / full - 1) < 0.1);
});

test("release removes the modules", async () => {
  const { p, play, send } = await start(); send(echo, intoEcho, release(1, 0.1, 0.1), release(2, 0.1, 0.1));
  play(0.15); assert.equal(p.blocks.size, 2); play(0.1); assert.equal(p.blocks.size, 0);
});

test("releasing one synth doesn't change another one in the same effect", async () => {
  const other = add(3, "FM", [], 2), held = note(0.1, { id: 3, note: 61, track: 1, off: 9 });
  const alone = await start(); alone.send(echo, other, held); alone.play(1.5); const expected = loudness(alone.play(0.5));
  const { p, play, send } = await start(); send(echo, intoEcho, other, held, release(1, 0.3, 0.2)); play(1.5);
  assert.equal(p.blocks.size, 2); assert.ok(expected > 0.005); assert.ok(Math.abs(loudness(play(0.5)) / expected - 1) < 0.01);
});

test("connecting a sounding synth to an effect and back keeps it sounding", async () => {
  const { play, send } = await start(); send(organ(1), add(2, "Amplifier", [["volume", 128]]), note(0.1, { note: 49, off: 9 })); play(0.5);
  const full = loudness(play(0.2)); send({ do: "connect", id: 1, to: 2, at: 0.8 }); play(0.2);
  assert.ok(Math.abs(loudness(play(0.2)) / full - 0.5) < 0.02); send({ do: "connect", id: 1, to: null, at: 1.2 }); play(0.2);
  assert.ok(Math.abs(loudness(play(0.2)) / full - 1) < 0.02);
});

test("reports a module SunVox doesn't have", async () => {
  const { send } = await start(); send(add(1, "Banjo"));
  assert.match(messages.shift().error, /could not create Banjo/);
});
