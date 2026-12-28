// Writes lib/negasonic/catalog.rb from the SunVox library itself.
// Run it again after upgrading ext/js:  node browser/tools/generate_catalog.cjs
// With --print, it shows the result instead of saving it.
const fs = require("fs"), path = require("path"), vm = require("vm");
const root = path.join(__dirname, "../.."), js = path.join(root, "ext/js");
const SYNTHS = ["Analog generator", "DrumSynth", "FM", "FMX", "Generator", "Kicker", "SpectraVoice"];
const EFFECTS = ["Amplifier", "Compressor", "DC Blocker", "Delay", "Distortion", "Echo", "EQ", "Filter", "Filter Pro", "Flanger", "LFO", "Pitch shifter", "Reverb", "Vibrato", "Vocal filter", "WaveShaper"];
// What SunVox can't tell us. Note offsets were measured: with them, MIDI note 60 sounds at 261 Hz.
// `envelope` is the part of the synth whose attack and release shape the loudness, which was measured too.
const EXTRAS = {
  "Analog generator": "note_offset: -23",
  "FM": "note_offset: 1, envelope: :c", "FMX": "note_offset: -11, envelope: :op5", "Generator": "note_offset: -23", "SpectraVoice": "note_offset: -7",
};
const number = n => String(n).replace(/\B(?=(\d{3})+$)/g, Math.abs(n) >= 10000 ? "_" : "");
const snake = s => s.replace(/\(.*?\)/g, "").replace(/([a-z])([A-Z][a-z])/g, "$1_$2").toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "").replace(/^(\d)/, "op$1").replace(/_(\d+)$/, "$1");
Object.assign(globalThis, { require, __dirname: js, __filename: path.join(js, "sunvox.js") });
vm.runInThisContext(fs.readFileSync(path.join(js, "sunvox.js"), "utf8") + "\nglobalThis.SunVoxLib = SunVoxLib;");
SunVoxLib({ wasmBinary: fs.readFileSync(path.join(js, "sunvox.wasm")), print() {}, printErr() {} }).then(l => {
  const str = s => l.allocate(l.intArrayFromString(s), "i8", l.ALLOC_NORMAL);
  const v = l._sv_init(0, 44100, 2, 2 | 8 | 16), version = [v >> 16, (v >> 8) & 255, v & 255].join("."); l._sv_open_slot(0);
  const list = (ruby, types) => types.map(type => {
    l._sv_lock_slot(0); const m = l._sv_new_module(0, str(type), str("x"), 0, 0, 0); l._sv_unlock_slot(0);
    if (m < 0) throw new Error("SunVox has no module called " + type);
    const seen = {}, ctls = [];
    for (let i = 0; i < l._sv_get_number_of_module_ctls(0, m); i++) {
      let n = snake(l.UTF8ToString(l._sv_get_module_ctl_name(0, m, i))); seen[n] = (seen[n] || 0) + 1; if (seen[n] > 1) n += seen[n];
      const [min, max, normal] = [l._sv_get_module_ctl_min, l._sv_get_module_ctl_max, l._sv_get_module_ctl_value].map(f => number(f(0, m, i, 2)));
      ctls.push(`Control.new(:${n}, ${i}, ${min}..${max}, ${normal})`);
    }
    const extras = EXTRAS[type] ? `,\n      ${EXTRAS[type]}` : "";
    return `    ${type === "DrumSynth" ? "DrumSynth" : ruby}.new(
      :${snake(type)}, "${type}",
      [
        ${ctls.join(",\n        ")}
      ]${extras}
    )`;
  }).join(",\n");
  const catalog = `# frozen_string_literal: true

# The synths and effects that SunVox has.
# Generated from SunVox ${version} by browser/tools/generate_catalog.cjs. Do not edit.
module Negasonic
  # One setting of a SunVox module, such as a reverb's room size.
  # It knows the setting's number in SunVox, its default and its limits, and rejects values outside
  # them. The value chosen in a song is kept in Device.
  Control = Data.define(:name, :index, :range, :default) do
    # The value to send to SunVox. What is only on or off also takes true and false.
    def check(value)
      value = { false => 0, true => 1 }.fetch(value, value) if on_or_off?
      return value.round if value.is_a?(Numeric) && range.cover?(value)

      raise SongError, "#{name} must be a number from #{range.min} to #{range.max}, not #{value.inspect}"
    end

    def on_or_off? = range == (0..1)
  end

  # A synth where every note is a different drum. The most useful ones have names.
  # It accepts those names, or SunVox's own note numbers, instead of musical notes.
  class DrumSynth < Synth
    # The SunVox note that plays each drum. The names came from measuring the sounds.
    DRUMS = { kick: 25, tom: 28, hat: 43, open_hat: 79, snare: 46 }.freeze

    private

    def number_for(note) = note.is_a?(Integer) ? note : DRUMS.fetch(note)
  end

  SYNTHS = [
${list("Synth", SYNTHS)}
  ].to_h { |synth| [synth.name, synth] }
  SYNTHS.merge!(analog: SYNTHS[:analog_generator], drums: SYNTHS[:drum_synth]).freeze

  EFFECTS = [
${list("SunvoxModule", EFFECTS)}
  ].to_h { |effect| [effect.name, effect] }.freeze
end
`;
  if (process.argv.includes("--print")) fs.writeSync(1, catalog);
  else fs.writeFileSync(path.join(root, "lib/negasonic/catalog.rb"), catalog);
  process.exit(0);
}).catch(e => { console.error(e); process.exit(1); });
