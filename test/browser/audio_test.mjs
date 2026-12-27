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
const drum = { do: "build", id: 1, devices: [{ type: "DrumSynth", values: [] }] };
const synth = { do: "build", id: 1, devices: [{ type: "Analog generator", values: [[0, 33], [1, 4], [4, 8]] }, { type: "Reverb", values: [[1, 90], [8, 40]] }] };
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

test("applies settings when building and when changing", async () => {
  const { p, play, send } = await start(); send(synth); play(0.1);
  const read = (device, control) => p.sv._sv_get_module_ctl_value(0, p.chains.get(1)[device], control, 2);
  assert.deepEqual([read(0, 0), read(0, 1), read(0, 4), read(1, 1), read(1, 8)], [33, 4, 8, 90, 40]);
  send({ do: "control", id: 1, device: 1, control: 1, value: 200, at: 0.3 });
  play(0.1); assert.equal(read(1, 1), 90); play(0.2); assert.equal(read(1, 1), 200);
});

test("ends notes", async () => {
  const { play, send } = await start(); send({ ...synth, devices: [{ type: "Analog generator", values: [] }] }, note(0.1, { note: 49 }));
  play(0.15); assert.ok(loudness(play(0.1)) > 0.01); play(0.2); assert.ok(loudness(play(0.2)) < 0.001);
});

const organ = id => ({ do: "build", id, devices: [{ type: "Analog generator", values: [] }] });

test("stop fades out, and then everything is silent and removed", async () => {
  const { p, play, send } = await start(); send(organ(1), note(0.1, { note: 49, off: 9 }), note(4, { note: 49 })); play(0.3);
  const before = loudness(play(0.2)); send({ do: "stop", fade: 1 });
  const fade = [0, 1, 2, 3].map(() => loudness(play(0.25)) / before);
  [0.77, 0.4, 0.15, 0.03].forEach((level, i) => assert.ok(Math.abs(fade[i] - level) < 0.05, `part ${i}: ${fade[i]}`));
  play(0.05); assert.equal(p.chains.size, 0); assert.ok(loudness(play(4)) < 0.001);
});

test("a song started during the fade plays on time and at full volume", async () => {
  const { p, play, send } = await start(); send(organ(1), note(0.1, { note: 49, off: 9 })); play(0.5);
  const full = loudness(play(0.3)); send({ do: "stop", fade: 2 }); play(0.2);
  send(organ(2), note(1.3, { id: 2, note: 49, off: 9 }));
  play(0.15); assert.ok(loudness(play(0.1)) < 0.001); assert.deepEqual([...p.chains.keys()], [2]);
  play(0.1); assert.ok(Math.abs(loudness(play(0.3)) / full - 1) < 0.1);
});

test("release removes the modules", async () => {
  const { p, play, send } = await start(); send(synth, { do: "release", id: 1, at: 0.1 });
  play(0.05); assert.equal(p.chains.size, 1); play(0.1); assert.equal(p.chains.size, 0);
});

test("reports a module SunVox doesn't have", async () => {
  const { send } = await start(); send({ do: "build", id: 1, devices: [{ type: "Banjo", values: [] }] });
  assert.match(messages.shift().error, /could not create Banjo/);
});
