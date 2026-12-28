// What the editor suggests while typing. `|` is the cursor.
import test from "node:test"; import assert from "node:assert"; import { execFileSync } from "node:child_process";
import { suggest } from "../../browser/suggestions.js";

const words = JSON.parse(execFileSync("ruby", ["-Ilib", "-rnegasonic", "-rjson", "-e", "print JSON.generate(Negasonic::Words.new.to_h)"]));
const at = code => suggest(code.slice(0, code.indexOf("|")), words);
const names = code => at(code).items.map(item => item.name);
const cases = (about, list) => test(about, () => list.forEach(([code, expected]) => assert.deepEqual(names(code), expected, code)));

cases("names of synths, effects, scales and chords", [
  ["with_synth :f|", ["fm", "fmx"]],
  ["with_synth(:f|", ["fm", "fmx"]],
  ["with_fx :rev|", ["reverb"]],
  ["with_fx :eq, :rev|", ["reverb"]],
  ["play scale(:c4, :minor_p|", ["minor_pentatonic"]],
  ["chord(:a3, :maj|", words.chords.filter(name => name.startsWith("maj") && name !== "maj")],
  ["scale(:|", []], // the first note
  ["chord_degree(:i, :a3, :dor|", ["dorian"]],
]);

test("every name after a colon", () => {
  assert.deepEqual(names("with_synth :|"), words.synths);
  assert.deepEqual(names("with_fx :|"), words.effects);
});

cases("options", [
  ["with_fx :reverb, w|", ["wet", "wave_shaper"]],
  ["with_fx(:reverb, w|) { }", ["wet", "wave_shaper"]],
  ["with_fx :reverb, wet: 50, ro|", ["room_size"]],
  ["with_fx reverb: { we|", ["wet"]],
  ["with_fx reverb: { wet: 50 }, echo: { we|", ["wet"]],
  ["with_fx reverb: { wet: 50 },\n        echo: { we|", ["wet"]],
  ["with_fx reverb: { wet: 50 }, ec|", ["echo"]],
  ["with_fx :reverb, echo: { wet: 50 }, w|", ["wave_shaper"]],
  ["with_fx re|", ["reverb"]],
  ["with_synth :analog, wave|", ["waveform"]],
  ["with_synth :analog,\n  wave|", ["waveform"]],
  ["with_synth :analog, reso|", ["f_resonance"]], // from the middle of a name
  ["cycle(ex|", ["expand"]],
  ["cycle(expand: 2, |) do", ["every", "sustain", "probability", "humanize"]],
]);

test("every option, without the ones already there", () => {
  const reverb = words.effect_options.reverb.map(option => option.name);
  assert.deepEqual(names("with_fx reverb: { |"), reverb);
  assert.deepEqual(names("with_fx reverb: { wet: 50, dry: 1, |"), reverb.filter(name => name !== "wet" && name !== "dry"));
  assert.deepEqual(names("with_fx :reverb, wet: 50, |"), reverb.filter(name => name !== "wet"));
  assert.deepEqual(names("cycle(|"), ["expand", "every", "sustain", "probability", "humanize"]);
});

cases("methods and drums, after two letters", [
  ["wi|", ["with_synth", "with_fx"]],
  ["with_fx(:eq) { pl|", ["play"]],
  ["with_synth :fm do\n  cy|", ["cycle"]],
  ["w|", []],
  ["with_synth(:drums) { play :ki|", ["kick"]],
  ["play :kick, [:op|", ["open_hat"]],
  ["play :r|", []],
  ["play sc|", ["scale"]],
]);

cases("nothing where it would get in the way", [
  ["|", []], ["play |", []], ["play :c4, |", []], ["play :c4\n|", []],
  ["with_fx :reverb|", []], ["x or|", []],
  ["with_fx :reverb, wet: |", []], ["with_fx :reverb, wet: 5|", []],
  ["with_fx :reverb do\n  |", []], ["with_fx(:reverb) { |", []],
  ["# with_fx :re|", []], ["puts \"with_fx :re|", []], ["puts \"# with\"; with_fx :rev|", ["reverb"]],
  ["with_synth :nope, |", []],
  ["notes.wi|", []], ["x = wit|", ["with_synth", "with_fx"]],
  ["with_fx :reverb, wet: rand(|", []],
]);

test("knows if a word needs finishing, because then Enter finishes it", () => {
  const started = code => at(code).started;
  assert.deepEqual([started("with_fx :rev|"), started("with_fx :filter|"), started("with_fx :eq, |")], [true, false, false]);
  assert.deepEqual(names("with_fx :filter|"), ["filter_pro"]);
});

test("what gets replaced, and with what", () => {
  const { from, items: [wet] } = at("with_fx :reverb, we|");
  assert.deepEqual([from, wet.text, wet.about], [17, "wet: ", "0 to 256, normally 40"]);
  assert.deepEqual([at("with_fx :re|").from, at("with_fx :re|").items[0].text], [8, ":reverb"]);
  assert.deepEqual(at("with_fx re|").items[0].text, "reverb: {  }");
  assert.equal(at("wi|").items[0].text, "with_synth");
});
