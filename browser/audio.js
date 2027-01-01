// Runs on the browser's audio thread, in the same file as ext/js/sunvox.js (see main.js).
const BASE = 1e6, FRAMES = 128, NOTE_OFF = 128, ALL_NOTES_OFF = 129, SET_BPM = 0x1f, TRACKS = 32;
const SET_PITCH = 133, HIGHEST = 30976; // the pitch of a note between two keys goes down from HIGHEST, 256 for each semitone
const FINE_VOLUME = 6, FULL = 32768; // for fading a block's amplifier

registerProcessor("sunvox", class extends AudioWorkletProcessor {
  constructor({ processorOptions }) {
    super();
    this.queue = []; this.blocks = new Map(); this.fading = [];
    this.tracks = Array.from({ length: TRACKS }, (_, number) => ({ number })); // SunVox plays one note at a time on each. The one used last is at the end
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
    if (m.do === "add") return this.addBlock(m);
    if (m.do === "stop") return this.endNotes();
    if (m.do === "change") return this.forgetNotes(m.at);
    if (m.do === "note") { this.enqueue({ do: "on", at: m.at, start: m.at, note: m }); this.enqueue({ do: "off", at: m.off, start: m.at, note: m }); } else this.enqueue(m);
  }

  // Forgets the notes that start from `time` on. The ones from before still get their end. If this comes late, some have
  // started already, and end now.
  forgetNotes(time) {
    this.queue = this.queue.filter(m => !(m.start >= time));
    this.tracks.filter(({ note }) => note?.at >= time).forEach(({ note }) => { note.off = currentTime; this.endNote(note); });
  }

  // Keeps the queue in time order. Events at the same time stay in the order they arrived.
  enqueue(m) { let i = this.queue.length; while (i > 0 && this.queue[i - 1].at > m.at) i--; this.queue.splice(i, 0, m); }

  newModule(type) {
    const sv = this.sv, name = this.text(type), module = sv._sv_new_module(0, name, name, 0, 0, 0);
    sv._free(name);
    if (module < 0) throw new Error("SunVox could not create " + type);
    return module;
  }

  // A block is a synth or effect, with an amplifier after it for its volume. Its sound goes `to` the block around it.
  addBlock({ id, type, values, to }) {
    const block = {};
    this.edit(() => {
      block.module = this.newModule(type); block.amplifier = this.newModule("Amplifier");
      this.sv._sv_connect_module(0, block.module, block.amplifier);
    });
    this.blocks.set(id, block);
    values.forEach(([control, value]) => this.control(block, control, value));
    this.connect(block, to);
  }

  control({ module, amplifier }, control, value) {
    const sv = this.sv, [target, number] = control === "volume" ? [amplifier, 0] : [module, control];
    if (sv._sv_get_module_ctl_value(0, target, number, 2) !== value) sv._sv_set_module_ctl_value(0, target, number, value, 2);
  }

  // SunVox can do this while the block sounds, without a click. Module 0 is the speakers.
  connect(block, to) {
    const input = id => id === null ? 0 : this.blocks.get(id).module;
    this.edit(() => {
      if (block.to !== undefined) this.sv._sv_disconnect_module(0, block.amplifier, input(block.to));
      this.sv._sv_connect_module(0, block.amplifier, input(to));
    });
    block.to = to;
  }

  // Lets go of every note and forgets the ones to come. The effects ring out by themselves.
  endNotes() {
    this.queue = this.queue.filter(m => m.do !== "on" && m.do !== "off");
    this.tracks.forEach(track => { track.note = null; });
    this.sv._sv_set_event_t(0, 1, this.time(currentTime));
    this.sv._sv_send_event(0, 0, ALL_NOTES_OFF, 0, 0, 0, 0);
  }

  // Every note has a track of its own while it sounds, so that they can overlap. If all are taken, it gets the oldest one's.
  startNote(note) {
    const track = this.tracks.find(track => !track.note) ?? this.tracks[0];
    track.note = note;
    this.tracks = [...this.tracks.filter(other => other !== track), track];
    this.sendNote(track, note.at, note.note, note.vel);
  }

  endNote(note) {
    const track = this.tracks.find(track => track.note === note);
    if (!track) return; // a newer note took it
    this.sendNote(track, note.off, NOTE_OFF, 0);
    track.note = null;
  }

  sendNote({ number, note: { id } }, at, pitch, velocity) {
    const block = this.blocks.get(id);
    if (!block) return;
    this.sv._sv_set_event_t(0, 1, this.time(at));
    if (Number.isInteger(pitch)) return this.sv._sv_send_event(0, number, pitch, velocity, block.module + 1, 0, 0);
    this.sv._sv_send_event(0, number, SET_PITCH, velocity, block.module + 1, 0, HIGHEST - pitch * 256);
  }

  perform(m) {
    if (m.do === "on") return this.startNote(m.note);
    if (m.do === "off") return this.endNote(m.note);
    const block = this.blocks.get(m.id);
    if (!block) return;
    if (m.do === "control") {
      this.control(block, m.control, m.value);
    } else if (m.do === "connect") {
      this.connect(block, m.to);
    } else if (m.do === "release") {
      this.fading.push(m);
    }
  }

  // Turns a released block down while its effects ring, and then removes it. Returns whether it still sounds.
  fade({ id, at, fade }) {
    const { module, amplifier, to } = this.blocks.get(id), level = 1 - (currentTime - at) / fade;
    if (level > 0) {
      // Inside a block that fades too, it would fade twice.
      if (!this.fading.some(other => other.id === to)) this.sv._sv_set_module_ctl_value(0, amplifier, FINE_VOLUME, FULL * Math.min(level, 1) ** 2, 2);
      return true;
    }
    this.edit(() => [module, amplifier].forEach(one => this.sv._sv_remove_module(0, one)));
    this.blocks.delete(id);
    return false;
  }

  process(_, [[left, right]]) {
    if (!this.sv) return true;
    try {
      while (this.queue.length && this.queue[0].at < currentTime + 0.01) this.perform(this.queue.shift());
      this.fading = this.fading.filter(released => this.fade(released));
      // Always ask for "now" on the browser's clock. Counting samples would drift after a dropout.
      this.sv._sv_audio_callback(this.buffer, FRAMES, 0, this.time(currentFrame / sampleRate));
      const heap = this.sv.HEAPF32, at = this.buffer >> 2;
      for (let i = 0; i < FRAMES; i++) { left[i] = heap[at + 2 * i]; right[i] = heap[at + 2 * i + 1]; }
    } catch (err) { this.fail(err); return false; }
    return true;
  }
});
