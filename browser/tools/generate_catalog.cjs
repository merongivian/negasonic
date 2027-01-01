// Writes lib/negasonic/sunvox/catalog.rb from the SunVox library itself.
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
// Normal values that aren't SunVox's. With a release of 0, the Generator cuts the wave at the end of each note, which clicks.
// Measured in all the synths: the others fade by themselves. 5 takes 20 ms.
const NORMAL = { "Generator": { release: 5 } };
// SunVox's own names for the values of a setting, as a song can write them: "LP 12dB" is lp_12db, "12dB" is db12.
function valueNames(text) {
  const plain = s => s.replace(/([A-Z]{2})([a-z])|([a-z])([A-Z]{2})/g, "$1$3_$2$4").toLowerCase().replace(/^-/, "minus_").replace(".", "").replace(/\+$/, "_plus").replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "").replace(/^(\d+)([a-z]*)$/, (_, n, unit) => (unit || "hz") + n).replace(/_(\d+)$/, "$1");
  const short = text.split(";").map(s => plain(s.replace(/\(.*?\)/g, "").trim()));
  return text.split(";").map((s, i) => short.indexOf(short[i]) === i ? short[i] : plain(s)); // what is in brackets only counts to tell two apart
}
const number = n => String(n).replace(/\B(?=(\d{3})+$)/g, Math.abs(n) >= 10000 ? "_" : "");
const snake = s => s.replace(/\(.*?\)/g, "").replace(/([a-z])([A-Z][a-z])/g, "$1_$2").toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "").replace(/^(\d)/, "op$1").replace(/_(\d+)$/, "$1");
Object.assign(globalThis, { require, __dirname: js, __filename: path.join(js, "sunvox.js") });
vm.runInThisContext(fs.readFileSync(path.join(js, "sunvox.js"), "utf8") + "\nglobalThis.SunVoxLib = SunVoxLib;");
SunVoxLib({ wasmBinary: fs.readFileSync(path.join(js, "sunvox.wasm")), print() {}, printErr() {} }).then(l => {
  const str = s => l.allocate(l.intArrayFromString(s), "i8", l.ALLOC_NORMAL);
  const v = l._sv_init(0, 44100, 2, 2 | 8 | 16), version = [v >> 16, (v >> 8) & 255, v & 255].join("."); l._sv_open_slot(0);
  // The library can't be asked for the names, but in its memory they follow the name of the setting. Only the memory
  // that this module filled counts, because others have settings with the same name.
  const names = (before, m, i) => {
    const name = l._sv_get_module_ctl_name(0, m, i), heap = new Uint32Array(l.HEAPU8.buffer), size = l._sv_get_module_ctl_max(0, m, i, 2) - l._sv_get_module_ctl_min(0, m, i, 2) + 1;
    for (let k = 0; k < heap.length - 1; k++) {
      if (heap[k] !== name || before[k] === name || !heap[k + 1] || heap[k + 1] >= heap.length * 4) continue;
      const text = l.UTF8ToString(heap[k + 1], 300);
      if (text.includes(";") && text.split(";").length === size) return valueNames(text);
    }
    return [];
  };
  // The names go in the same line if they fit in 120 letters, and below it if they don't.
  const withNames = (control, list) => {
    if (!list.length) return control + ")";
    if (`          ${control}, %i[${list.join(" ")}]),`.length <= 120) return `${control}, %i[${list.join(" ")}])`;
    const indent = " ".repeat(22), lines = [""];
    list.forEach(name => (lines.at(-1) + " " + name).length > 90 ? lines.push(name) : lines.push(`${lines.pop()} ${name}`.trim()));
    return `${control},\n${indent}%i[${lines.join(`\n${indent}   `)}])`;
  };
  const list = (ruby, types) => types.map(type => {
    const before = new Uint32Array(l.HEAPU8.buffer).slice(); l._sv_lock_slot(0); const m = l._sv_new_module(0, str(type), str("x"), 0, 0, 0); l._sv_unlock_slot(0);
    if (m < 0) throw new Error("SunVox has no module called " + type);
    const seen = {}, ctls = [];
    for (let i = 0; i < l._sv_get_number_of_module_ctls(0, m); i++) {
      let n = snake(l.UTF8ToString(l._sv_get_module_ctl_name(0, m, i))); seen[n] = (seen[n] || 0) + 1; if (seen[n] > 1) n += seen[n];
      const [min, max, normal] = [l._sv_get_module_ctl_min, l._sv_get_module_ctl_max, l._sv_get_module_ctl_value].map(f => number(f(0, m, i, 2)));
      ctls.push(withNames(`Control.new(:${n}, ${i}, ${min}..${max}, ${NORMAL[type]?.[n] ?? normal}`, names(before, m, i)));
    }
    const extras = EXTRAS[type] ? `,\n        ${EXTRAS[type]}` : "";
    return `      ${type === "DrumSynth" ? "DrumSynth" : ruby}.new(
        :${snake(type)}, "${type}",
        [
          ${ctls.join(",\n          ")}
        ]${extras}
      )`;
  }).join(",\n");
  const catalog = `# frozen_string_literal: true

# Generated from SunVox ${version} by browser/tools/generate_catalog.cjs. Do not edit.
module Negasonic
  # The synths and effects that SunVox has, with their settings.
  module Sunvox
    # A synth where every note is a different drum. The most useful ones have names.
    # It accepts those names, or SunVox's own note numbers, instead of musical notes.
    class DrumSynth < Synth
      # The SunVox note that plays each drum. The names came from measuring the sounds.
      DRUMS = { kick: 25, tom: 28, hat: 43, open_hat: 79, snare: 46 }.freeze

      def note_name(sunvox_note) = (DRUMS.key(sunvox_note) || sunvox_note).to_s

      # A higher note is another drum, so they stay.
      def transpose(sunvox_note, _semitones) = sunvox_note
      def pitch(_sunvox_note) = nil

      private

      def number_for(note)
        return note if note.is_a?(Integer)

        DRUMS.fetch(note) do
          names = DRUMS.keys.map(&:inspect).join(", ")
          raise SongError, "I can't play #{note.inspect} on the drums. They have: #{names}"
        end
      end
    end

    SYNTHS = [
${list("Synth", SYNTHS)}
    ].to_h { |synth| [synth.name, synth] }
    SYNTHS.merge!(analog: SYNTHS[:analog_generator], drums: SYNTHS[:drum_synth]).freeze

    EFFECTS = [
${list("Unit", EFFECTS)}
    ].to_h { |effect| [effect.name, effect] }.freeze
  end
end
`;
  if (process.argv.includes("--print")) fs.writeSync(1, catalog);
  else fs.writeFileSync(path.join(root, "lib/negasonic/sunvox/catalog.rb"), catalog);
  process.exit(0);
}).catch(e => { console.error(e); process.exit(1); });
