// Runs on the browser's audio thread, in the same file as ext/js/sunvox.js (see main.js).
const BASE = 1e6, FRAMES = 128, NOTE_OFF = 128, ALL_NOTES_OFF = 129, CLEAN_SYNTHS = 130, SET_BPM = 0x1f;
const QUICK_FADE = 0.1; // seconds. Ends before the first note of a new song

registerProcessor("sunvox", class extends AudioWorkletProcessor {
  constructor({ processorOptions }) {
    super();
    this.queue = []; this.chains = new Map(); this.level = 1; this.fadeStep = 0; this.ending = [];
    this.port.onmessage = e => { try { e.data.forEach(m => this.receive(m)); } catch (err) { this.fail(err); } };
    this.start(processorOptions.wasm).catch(err => this.fail(err));
  }

  fail(err) { this.port.postMessage({ error: String(err.stack || err) }); }

  async start(wasm) {
    const sv = await SunVoxLib({ wasmBinary: new Uint8Array(wasm), print() {}, printErr() {} });
    if (sv._sv_init(0, sampleRate, 2, 2 | 8 | 16) < 0) throw new Error("SunVox could not start"); // our own audio callback, float, one thread
    sv._sv_open_slot(0); sv._sv_set_autostop(0, 0);
    this.ticks = sv._sv_get_ticks_per_second();
    // SunVox rounds notes to its internal clock. The fastest tempo keeps that under 4 ms.
    sv._sv_set_event_t(0, 1, 0); sv._sv_send_event(0, 0, 0, 0, 0, SET_BPM, 800);
    this.buffer = sv._malloc(FRAMES * 8);
    this.sv = sv;
    this.port.postMessage({ ready: true });
  }

  text(s) { return this.sv.allocate(this.sv.intArrayFromString(s), "i8", this.sv.ALLOC_NORMAL); }
  time(seconds) { return BASE + Math.round(seconds * this.ticks); }
  edit(change) { this.sv._sv_lock_slot(0); try { change(); } finally { this.sv._sv_unlock_slot(0); } }

  receive(m) {
    if (m.do === "build") return this.build(m);
    if (m.do === "stop") return this.fadeOut(m.fade);
    if (m.do === "note") { this.add({ ...m, do: "on" }); this.add({ ...m, do: "off", at: m.off }); } else this.add(m);
  }

  // Keeps the queue in time order. Events at the same time stay in the order they arrived.
  add(m) { let i = this.queue.length; while (i > 0 && this.queue[i - 1].at > m.at) i--; this.queue.splice(i, 0, m); }

  build({ id, devices }) {
    if (this.fadeStep) this.fadeStep = 1 / (QUICK_FADE * sampleRate);
    const sv = this.sv, modules = [];
    this.edit(() => {
      for (const { type } of devices) {
        const name = this.text(type), module = sv._sv_new_module(0, name, name, 0, 0, 0); sv._free(name);
        if (module < 0) throw new Error("SunVox could not create " + type);
        modules.push(module);
      }
      modules.forEach((m, i) => sv._sv_connect_module(0, m, modules[i + 1] ?? 0));
    });
    devices.forEach(({ values }, i) => values.forEach(([control, value]) => {
      if (sv._sv_get_module_ctl_value(0, modules[i], control, 2) !== value) sv._sv_set_module_ctl_value(0, modules[i], control, value, 2);
    }));
    this.chains.set(id, modules);
  }

  // The song goes on while its volume goes down. Then its modules are removed.
  fadeOut(seconds) { this.ending = [...this.chains.keys()]; this.fadeStep = 1 / (seconds * sampleRate); }

  // Notes of the old song that are still in the queue have no modules now, so `perform` skips them.
  endFade() {
    this.silence(); this.ending.forEach(id => this.perform({ do: "release", id }));
    this.level = 1; this.fadeStep = 0;
  }

  silence() {
    this.sv._sv_set_event_t(0, 1, this.time(currentTime));
    this.sv._sv_send_event(0, 0, ALL_NOTES_OFF, 0, 0, 0, 0); this.sv._sv_send_event(0, 0, CLEAN_SYNTHS, 0, 0, 0, 0);
  }

  perform(m) {
    const sv = this.sv, modules = this.chains.get(m.id);
    if (!modules) return;
    if (m.do === "on" || m.do === "off") {
      sv._sv_set_event_t(0, 1, this.time(m.at));
      sv._sv_send_event(0, m.track, m.do === "on" ? m.note : NOTE_OFF, m.do === "on" ? m.vel : 0, modules[0] + 1, 0, 0);
    } else if (m.do === "control") {
      sv._sv_set_module_ctl_value(0, modules[m.device], m.control, m.value, 2);
    } else if (m.do === "release") {
      this.edit(() => modules.forEach(module => sv._sv_remove_module(0, module)));
      this.chains.delete(m.id);
    }
  }

  process(_, [[left, right]]) {
    if (!this.sv) return true;
    try {
      while (this.queue.length && this.queue[0].at < currentTime + 0.01) this.perform(this.queue.shift());
      // Always ask for "now" on the browser's clock. Counting samples would drift after a dropout.
      this.sv._sv_audio_callback(this.buffer, FRAMES, 0, this.time(currentFrame / sampleRate));
      const heap = this.sv.HEAPF32, at = this.buffer >> 2;
      for (let i = 0; i < FRAMES; i++) {
        const volume = this.level ** 2; // squared, because that sounds like an even fade
        left[i] = heap[at + 2 * i] * volume; right[i] = heap[at + 2 * i + 1] * volume;
        this.level = Math.max(0, this.level - this.fadeStep);
      }
      if (this.level === 0) this.endFade();
    } catch (err) { this.fail(err); return false; }
    return true;
  }
});
