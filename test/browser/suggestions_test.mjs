// What the editor suggests while typing. `|` is the cursor.
import test from "node:test"; import assert from "node:assert"; import { execFileSync } from "node:child_process";
import { suggest } from "../../browser/suggestions.js";

const words = JSON.parse(execFileSync("ruby", ["-Ilib", "-rnegasonic", "-rjson", "-e", "print JSON.generate(Negasonic::Editor::Words.new.to_h)"]));
const at = code => suggest(code.slice(0, code.indexOf("|")), words);
const names = code => at(code).items.map(item => item.name);
const cases = (about, list) => test(about, () => list.forEach(([code, expected]) => assert.deepEqual(names(code), expected, code)));

cases("names of synths, effects, scales and chords", [
  ["synth :f|", ["fm", "fmx"]],
  ["synth(:f|", ["fm", "fmx"]],
  ["fx :rev|", ["reverb"]],
  ["fx :eq, :rev|", ["reverb"]],
  ["play scale(:c4, :minor_p|", ["minor_pentatonic"]], ["play scale(:c4, semi|", ["semitones"]], ["play scale(:c4, semitones: [0, 2], num|", ["num_octaves"]],
  ["chord(:a3, :maj|", words.chords.filter(name => name.startsWith("maj") && name !== "maj")],
  ["play scale(:c4, :major), :minor_p|", []],
  ["play chord(:c4, :major), scale(:c4, :minor_p|", ["minor_pentatonic"]],
  ["chord_degree(:i, :a3, :dor|", ["dorian"]],
]);

test("every name after a colon", () => {
  assert.deepEqual(names("synth :|"), words.synths);
  assert.deepEqual(names("fx :|"), words.effects);
});

cases("options", [
  ["fx :reverb, w|", ["wet", "wave_shaper"]],
  ["fx(:reverb, w|) { }", ["wet", "wave_shaper"]],
  ["fx :reverb, wet: 50, ro|", ["room_size"]],
  ["fx reverb: { we|", ["wet"]],
  ["fx reverb: { wet: 50 }, echo: { we|", ["wet"]],
  ["fx reverb: { wet: 50 },\n        echo: { we|", ["wet"]],
  ["fx reverb: { wet: 50 }, ec|", ["echo"]],
  ["fx :reverb, echo: { wet: 50 }, w|", ["wave_shaper"]],
  ["fx re|", ["reverb"]],
  ["synth :analog, wave|", ["waveform"]],
  ["synth :analog,\n  wave|", ["waveform"]],
  ["synth :analog, reso|", ["f_resonance"]], // from the middle of a name
  ["cycle(su|", ["sustain"]],
  ["cycle(attack: 2, |) do", ["sustain", "maybe", "punchcard", "release"]],
]);

const FX = words.effects, reverb = words.effect_options.reverb.map(option => option.name);

cases("the effects of a synth", [
  ["synth :analog, f|", ["fx", ...words.synth_options.analog.map(option => option.name).filter(name => name[0] === "f" && name !== "fx")]],
  ["synth :fm, fx: |", FX], ["synth :fm, fx: :|", FX], ["synth(:fm, fx: :rev|", ["reverb"]], ["synth(:fm, fx: rev|", ["reverb"]],
  ["synth :fm, fx: [|", FX], ["synth :fm, fx: [:|", FX], ["synth :fm, volume: 50, fx: [:eq, :rev|", ["reverb"]],
  ["synth :fm, fx: [:eq, rev|", ["reverb"]], ["synth :fm, fx: [:eq,\n  reverb: { we|", ["wet"]],
  ["synth :fm, fx: { |", FX], ["synth :fm, fx: { rev|", ["reverb"]], ["synth :fm, fx: { reverb: { |", reverb],
  ["synth :fm, fx: { reverb: { wet: 50, |", reverb.filter(name => name !== "wet")],
  ["synth :fm, fx: { reverb: { wet: 50 }, |", FX.filter(name => name !== "reverb")], ["synth :fm, fx: { :|", []],
  ["synth :fm, fx: [reverb: { wet: 50 }, :|", []], ["synth :fm, fx: [reverb: { wet: 50 }, |", FX.filter(name => name !== "reverb")],
  ["synth :fm, fx: [:eq] |", []], ["synth :fm, fx: :eq |", []], ["synth :fm, volume: |", []],
  ["synth :fm, fx: [:eq], vol|", ["volume"]], ["synth :fm, fx: { eq: {} }, fx|", []],
]);

test("an effect of a synth gets braces when it can have settings", () => {
  const text = code => at(code).items[0].text;
  assert.deepEqual([text("synth :fm, fx: rev|"), text("synth :fm, fx: [:rev|"), text("synth :fm, fx: [|")], [":reverb", ":reverb", ":amplifier"]);
  assert.deepEqual([text("synth :fm, fx: [rev|"), text("synth :fm, fx: { rev|")], ["reverb: {  }", "reverb: {  }"]);
});

test("every option, without the ones already there", () => {
  const reverb = words.effect_options.reverb.map(option => option.name);
  assert.deepEqual(names("fx reverb: { |"), reverb);
  assert.deepEqual(names("fx reverb: { wet: 50, dry: 1, |"), reverb.filter(name => name !== "wet" && name !== "dry"));
  assert.deepEqual(names("fx :reverb, wet: 50, |"), reverb.filter(name => name !== "wet"));
  assert.deepEqual(names("cycle(|"), ["sustain", "maybe", "punchcard", "attack", "release"]);
});

test("alternate suggests its notes right away, like chord", () => {
  const notes = [...words.notes.filter(name => name.endsWith("4")), "rest", "hold"], drums = [...words.drums, "rest", "hold"];
  ["play alternate(|", "play alternate(:|", "play :c4, alternate(:c4, |", "play alt(|", "play choose(|", "play stack(|", "play steps(|", "play maybe(|", "play alternate([|"].forEach(code => assert.deepEqual(names(code), notes, code));
  ["synth(:drums) { play alternate(|", "synth(:drums) { play alternate(:kick, :|"].forEach(code => assert.deepEqual(names(code), drums, code));
  assert.equal(at("play alternate(|").items[0].text, ":c4");
});

cases("settings that a name alone turns on", [
  ["cycle(:|", ["maybe", "punchcard"]], ["cycle(:punchcard, :|", ["maybe"]], ["cycle(:punchcard, su|", ["sustain"]],
  ["synth(:kicker, :no|", ["no_click"]], ["synth(:drums, :p|", ["punchcard"]], ["synth(:fm, pun|", ["punchcard"]], ["synth(:kicker, :no_click, wave|", ["waveform"]],
  ["fx(:reverb, :fr|", ["freeze"]], ["fx(:reverb, :freeze, we|", ["wet"]], ["fx(:delay, :reverb, :fr|", ["freeze"]],
  ["synth(:fm, fx: [:reverb, :fr|", ["freeze"]], ["fx(:wave_shaper, :dc|", ["dc_blocker"]],
]);

cases("alternate takes what play does", [
  ["synth(:drums) { play alternate(:ki|", ["kick"]],
  ["synth(:drums) { play :kick, alternate(:hat, [:sn|", ["snare"]],
  ["synth(:drums) { play alternate(:hat, :kick), :sn|", ["snare"]],
  ["synth(:drums) { play :kick, maybe(:sn|", ["snare"]], ["synth(:drums) { play maybe(:kick, :sn|", ["snare"]], ["synth(:drums) { play maybe([:kick, :sn|", ["snare"]], ["play may|", ["maybe"]], ["play ste|", ["steps"]], ["play steps(:c4, of|", ["of"]], ["play maybe(:c4, cha|", ["chance"]], ["every cy|", ["cycle"]], ["every cycle: 4, at|", ["at"]], ["play las|", []], ["sometimes cha|", ["chance"]], ["peek of|", ["of"]], ["play peek(:c4, at|", ["at"]], ["peek pa|", ["parts"]], ["play pe|", ["peek"]], ["synth(:drums) { play every(:sn|", ["snare"]], ["play eve|", ["every"]], ["play maybe(:c4, chance: |", []], ["alternate do|", []], ["alternate do\n  pla|", ["play"]], ["synth(:drums) do\n  choose do\n    play :sn|", ["snare"]], ["play maybe(:c4, chance: 0.8, cha|", []], ["play steps(:c4, of: |", []], ["play steps(:c4, of: 4, per|", []], ["play cho|", ["choose", "chord", "chord_degree"]],
  ["play alt|", ["alternate"]], ["synth(:drums) { play alt(:kick, :sn|", ["snare"]],
]);

const CHANGES = ["steps", "rhythm", "plus", "minus", "up", "down", "repeat", "reverse", "shuffle", "rotate", "late", "maybe", "every", "sometimes", "synth", "fx", "peek"];
cases("one after the other, around lines", [
  ["every(cycle: 4).pe|", ["peek"]], ["every(cycle: 4).|", CHANGES], ["rhythm(\"x..x\").|", CHANGES], ["every(cycle: 4).rhythm(3, of: 8).ma|", ["maybe"]],
  ["sometimes.ev|", ["every"]], ["cycle do\n  every(cycle: 4)\n    .pe|", ["peek"]],
]);

cases("the changes after a play", [
  ["play(:c4).ev|", ["every"]], ["play(:c4).sta|", ["stack"]], ["play(:c4).rev|", ["reverse"]], ["play(:c4).rhy|", ["rhythm"]], ["play(:c4).ea|", []],
  ["play(:c4)\n  .ev|", ["every"]], ["play(scale(:c4, :major).first(3))\n  # .up(1)\n\n  .every(cycle: 2) { it.reverse }\n  .may|", ["maybe"]],
  ["play(:c4)\n  .rhythm(3, of: 8)\n  .r|", ["rhythm", "reverse", "repeat", "rotate"]], ["play(:c4).every(cycle: 4).rev|", ["reverse"]],
  ["play(:c4).every(cycle: 4) { it.pe|", ["peek"]], ["play(:c4).every(cycle: 4) { it.up(1).may|", ["maybe"]], ["play(:c4) # low\n  .every(cycle: 2) do\n    it.reverse\n  end\n  .so|", ["sometimes"]],
  ["play(:c4).rhythm(3, o|", ["of"]], ["play(:c4).every(cycle: 4).peek(at|", ["at"]], ["play(:c4).sometimes.every(cy|", ["cycle"]], ["play(:c4)\n  .every(no|", ["notes"]],
  ["play(:c4).every(cycle: 4).maybe(ch|", ["chance", "choose", "chord", "chord_degree"]], ["play(:c4).every(cycle: 4) { cho|", ["choose", "chord", "chord_degree"]],
  ["[:c4].r|", ["reverse", "repeat", "rhythm", "rotate"]], ["play [:c4].ev|", []], ["play scale(:c4, :major).pe|", []], ["play(:c4); [:c4].ev|", []],
]);

cases("a slider for any number", [
  ["play steps(:c4, of: sl|", ["slider"]], ["fx :reverb, wet: sl|", ["slider"]], ["play :c4, sustain: |", []],
]);

cases("the seed of random methods", [
  ["play scale(:c4, :major).shuffle(se|", ["seed"]], ["[:c4].sample(4, se|", ["seed"]], ["play rand(60..72, se|", ["seed"]],
  ["play [:c4].shuffle, su|", ["sustain"]], ["play rand, su|", ["sustain"]], ["play [:c4].shuffle(seed: 3), su|", ["sustain"]],
]);

cases("the scale of up and down", [
  ["play [:c4].up(1, sc|", ["scale"]], ["play scale(:c4, :major).down(2, s|", ["scale"]], ["play scale(:c4, :major).up(1), su|", ["sustain"]], ["play scale(:c4, :major).u|", ["up"]],
]);

cases("repeat takes a number, and its block the patterns", [
  ["play [:c4].rep|", ["repeat"]], ["play [:c4].repeat(c|", []], ["play(:c4).repeat(2) { cho|", ["choose", "chord", "chord_degree"]],
  ["play [:c4].repeat(2), su|", ["sustain"]],
]);

cases("the steps of a rhythm", [
  ["play [:c4].rhy|", ["rhythm"]], ["play [:c4].rhythm(3, o|", ["of"]], ["play(:c4).every(cycle: 2) { it.rhythm(3, o|", ["of"]], ["play [:c4].rhythm(3, of: 8, o|", []],
]);

cases("freeze has options, and no notes", [
  ["free|", ["freeze"]], ["freeze se|", ["seed"]], ["freeze(seed: 30, |", ["cycles"]], ["freeze seed: 30 do\n  play :c4, choo|", ["choose"]],
]);

cases("methods, after two letters", [
  ["syn|", ["synth"]],
  ["fx(:eq) { pl|", ["play", "plus"]],
  ["synth :fm do\n  cy|", ["cycle"]],
  ["w|", []],
  ["play sc|", ["scale"]],
]);

const DRUMS = ["kick", "tom", "hat", "open_hat", "snare", "rest", "hold"], C = ["c4", "c3", "c5", "c2", "c6", "c1", "c7", "c8"];
const drums = code => [code + "play :|", DRUMS], notes = code => [code + "play :sna|", []];

cases("drums inside synth :drums, and notes everywhere else", [
  drums("synth :drums do\n  "), drums("synth(:drums) { "), drums("synth :drum_synth, volume: 50 do\n"),
  drums("synth :drums do\n  cycle do\n    play :kick\n    "), drums("synth :drums do\n  4.times { play :kick }\n  "),
  drums("synth :drums do\n  if rand > 0.5\n    play :hat\n  end\n  play :hat if rand > 0.5\n  "),
  drums("synth :drums do\n  beat = if true\n    1\n  end\n  def hit = 1\n  def two\n    2\n  end\n  while rand > 0.5 do\n    1\n  end\n  "),
  drums("synth :drums, fx: { reverb: { wet: 50 } } do\n  "), drums("synth(:drums, fx: [:eq, reverb: { wet: 50 }]) { "),
  drums("synth(:drums, fx: [{ eq: {} }]) { "), notes("synth(:fm, fx: { eq: {} }) { "),
  drums("synth :drums do\n  fx reverb: { wet: 50 } do\n    "), drums("synth :fm do\n  synth(:drums) { "),
  drums("synth :drums do\n  # end\n  puts 'end'\n  "),
  notes(""), notes("synth :fm do\n  "), notes("synth :drums do\n  play :kick\nend\n"), notes("synth(:drums) { play :kick }\n"),
  notes("synth(:drums) { synth(:fm) { "), notes("synth(sound) { "), notes("synth(:drums) { synth(sound) { "),
  ["synth(:drums) { play :kick, [:op|", ["open_hat"]],
  ["synth(:drums) { play :c|", []],
]);

const MIDDLE = words.notes.filter(name => name.endsWith("4"));

cases("every value of a scale or a chord, with or without the colon", [
  ["play scale(|", MIDDLE], ["scale(:|", MIDDLE], ["chord(|", MIDDLE], ["play scale |", MIDDLE],
  ["scale(:c4, |", words.scales], ["scale(:c4, :|", words.scales], ["scale(:c4, minor_p|", ["minor_pentatonic"]],
  ["scale :c4, |", words.scales], ["chord(:c4, |", words.chords], ["scale(notes.first, |", words.scales],
  ["scale(:c4, :major, |", ["num_octaves"]], ["scale(:c4, :major, oct|", ["num_octaves"]],
  ["scale(:c4, :major, num_octaves: |", []], ["scale(:c4, :major, num_octaves: 2, |", []],
  ["chord(:c4, :major, |", ["num_octaves", "invert"]], ["chord(:c4, :major, invert: 1, |", ["num_octaves"]],
  ["chord_degree(|", words.degrees], ["chord_degree(:v|", ["vi", "vii"]], ["chord_degree(:i, |", MIDDLE],
  ["chord_degree(:i, :c4, |", words.scales], ["chord_degree(:i, :c4, :major, |", []], ["chord_degree(:i, :c4, :major, 3, |", ["invert"]],
  ["scale(:c4, :major, :|", []], ["scale(cho|", ["choose", "chord", "chord_degree"]],
]);

test("a name chosen without the colon gets one", () => assert.equal(at("scale(:c4, maj|").items[0].text, ":major"));

cases("notes, after a letter", [
  ["play :|", []],
  ["synth(:fm) { play :c4, [:g4|", []],
  ["play :re|", ["rest"]],
  ["scale(:gs|", ["gs4", "gs3", "gs5", "gs2", "gs6", "gs1", "gs7", "gs8"]], ["scale(:re|", []],
  ["synth(:drums) { play scale(:gs|", ["gs4", "gs3", "gs5", "gs2", "gs6", "gs1", "gs7", "gs8"]],
  ["chord_degree(:i, :bb|", ["bb4", "bb3", "bb5", "bb2", "bb6", "bb1", "bb7", "bb8"]],
]);

test("the nearest octave comes first, and short names are finished", () => {
  const typed = code => [names(code).slice(0, 8), at(code).started];
  assert.deepEqual(typed("play :c|"), [C, false]);
  for (const letter of "abcdefg") assert.equal(names(`play :${letter}|`)[0], letter + "4");
  assert.deepEqual([at("play :r|").started, at("play :h|").started, at("play :c4|").started], [false, false, false]);
});

test("methods of a list", () => {
  const all = words.list_methods.map(method => method.name);
  for (const code of ["scale(:c4, :major).|", "play chord(:c4, :major).|", "[:c4, :e4].|"]) assert.deepEqual(names(code), all, code);
  assert.deepEqual(names("play notes.rev|"), ["reverse"]);
  assert.deepEqual(names("4.ti|"), ["times"]);
  assert.deepEqual([names("notes.|"), names("0.|"), names("4.|"), names("4.rev|"), names("play(0.5|")], [[], [], [], [], []]);
  const { from, items } = at("[:c4].rev|"); assert.deepEqual([from, items[0].text], [6, "reverse"]);
});

cases("nothing where it would get in the way", [
  ["|", []], ["play |", []], ["play :c4, |", []], ["play :c4\n|", []],
  ["fx :reverb|", []], ["x or|", []],
  ["fx :reverb, wet: |", []], ["fx :reverb, wet: 5|", []],
  ["fx :reverb do\n  |", []], ["fx(:reverb) { |", []],
  ["# fx :re|", []], ["puts \"fx :re|", []], ["puts \"# with\"; fx :rev|", ["reverb"]],
  ["synth :nope, |", []],
  ["notes.wi|", []], ["wait..re|", []], ["x = syn|", ["synth"]],
  ["fx :reverb, wet: rand(|", ["seed"]],
]);

test("knows if a word needs finishing, because then Enter finishes it", () => {
  const started = code => at(code).started;
  assert.deepEqual([started("fx :rev|"), started("fx :filter|"), started("fx :eq, |")], [true, false, false]);
  assert.deepEqual(names("fx :filter|"), ["filter_pro"]);
});

test("an option isn't finished until it has its colon", () => {
  for (const [code, text] of [["synth :fm, fx|", "fx: "], ["fx :reverb, wet|", "wet: "], ["cycle(sustain|", "sustain: "], ["fx reverb|", "reverb: {  }"]]) {
    assert.deepEqual([at(code).items[0].text, at(code).started], [text, true], code);
  }
});

test("what gets replaced, and with what", () => {
  const { from, items: [wet] } = at("fx :reverb, we|");
  assert.deepEqual([from, wet.text, wet.about], [12, "wet: ", "0 to 256, normally 40"]);
  assert.deepEqual([at("fx :re|").from, at("fx :re|").items[0].text], [3, ":reverb"]);
  assert.deepEqual(at("fx re|").items[0].text, "reverb: {  }");
  assert.equal(at("syn|").items[0].text, "synth");
});

cases("a change around plays can be for each of them", [
  ["reverse(:|", ["each"]], ["reverse :e|", ["each"]], ["plus(12, :e|", ["each"]], ["up(1, :|", ["each"]],
  ["every(cycle: 2).peek(of: 2).plus(12, :|", ["each"]], ["every(cycle: 2)\n  .reverse(:|", ["each"]],
  ["shuffle(:|", ["each"]], ["rotate(1, :|", ["each"]], ["every(cycle: 2).rotate(:|", ["each"]], ["play(:c4).rotate(1, :|", []], ["rota|", ["rotate"]], ["late(0.5, :|", ["each"]], ["every(cycle: 2).late(0.5, :|", ["each"]], ["lat|", ["late"]], ["play(:c4).lat|", ["late"]], ["shuffle(:each, se|", ["seed"]], ["every(cycle: 2).shuffle(:|", ["each"]], ["play(:c4).shuffle(:|", []], ["shuf|", ["shuffle"]], ["play :c4, shuf|", []],
  ["peek(of: 2).synth(:fm, :ea|", ["each"]], ["peek(of: 2).fx(:reverb, :ea|", ["each"]], ["play(:c4).synth(:fm, :ea|", []], ["play(:c4).fx(:reverb, :ea|", []],
  ["play(:c4).plus(12, :|", []], ["play(:c4)\n  .reverse(:|", []], ["play(:c4).every(cycle: 2).plus(12, :|", []], ["play :c4 do\n  reverse :e|", []],
  ["play notes.reverse, :fs4|", []], ["play notes.reverse, :fs|", ["fs4", "fs3", "fs5", "fs2", "fs6", "fs1", "fs7", "fs8"]], ["plus(sl|", ["slider"]],
  ["riff = phrase { play :c4 }\nplay(riff).reverse(:|", ["each"]], ["riff = phrase { play :c4 }\nplay riff do\n  every(cycle: 2).plus(12, :e|", ["each"]], ["riff = phrase { play :c4 }\nplay(:c4).reverse(:|", []],
]);

cases("palindrome goes after a play, or in its block", [
  ["play(:c4).pal|", ["palindrome"]], ["play(:c4) { it.pal|", ["palindrome"]], ["play :c4 do\n  pal|", ["palindrome"]], ["play [:c4].pal|", ["palindrome"]],
  ["play(:c4).every(cycle: 2).pal|", ["palindrome"]], ["pal|", []], ["play :c4\npal|", []], ["every(cycle: 2).pal|", []], ["play :c4, pal|", []],
]);

cases("the options of a play", [
  ["play :c4, su|", ["sustain"]], ["play :c4, sustain: 1, re|", ["release"]], ["play :c4, attack: 2, at|", []], ["synth(:fm) { play [:c4, :e4], rel|", ["release"]],
  ["play su|", []], ["play :c4, |", []], ["play 1, sc|", ["scale", "scale"]], ["play 1, scale: [:c, :minor_p|", ["minor_pentatonic"]], ["scale(:c4, :major) do\n  pla|", ["play"]], ["synth(:drums) { play 1, sc|", ["scale"]], ["synth(:drums) { play :kick, re|", []], ["synth(:drums) { play :kick, su|", ["sustain"]],
]);

cases("the names of a value", [
  ["synth(:kicker, waveform: |", ["triangle", "square", "sin"]], ["synth(:kicker, waveform: :s|", ["square", "sin"]], ["synth :kicker, waveform: sq|", ["square"]],
  ["fx :vocal_filter, vowel1: |", ["a", "e", "i", "o", "u"]], ["fx reverb: { freeze: |", ["true", "false"]], ["synth(:fm, fx: { filter: { type: :n|", ["notch"]],
  ["synth(:kicker, waveform: :sin |", []], ["fx :reverb, wet: |", []], ["fx :reverb, freeze: true|", []],
  ["cycle(punchcard: |", ["true", "false"]], ["cycle(sustain: 1, punchcard: t|", ["true"]], ["cycle(sustain: |", []],
  ["cycle(punchcard: |", ["true", "false"]],
]);

cases("effects for the notes of a play", [
  ["play(:c4).f|", ["fx", "first"]], ["play(:c4).every(cycle: 4).f|", ["fx", "first"]], ["every(cycle: 4).f|", ["fx"]], ["play(:c4).fx(:rev|", ["reverb"]],
  ["play(:c4).fx(:reverb, we|", ["wet"]], ["play(:c4) { every(cycle: 4).fx(:reverb, we|", ["wet"]], ["play(:c4).maybe { it.fx(:reverb, we|", ["wet"]],
  ["synth(:drums) { play(:kick).fx(:reverb)\nplay :kic|", ["kick"]],
]);

cases("another synth for the notes of a play", [
  ["play(:c4).sy|", ["synth"]], ["play(:c4).every(cycle: 4).sy|", ["synth"]], ["every(cycle: 4).sy|", ["synth"]], ["play :c4 do\n  sy|", ["synth"]],
  ["play(:c4).synth(:kic|", ["kicker"]], ["play(:c4).every(cycle: 4) { it.synth(:kic|", ["kicker"]], ["play(:c4).synth(:fm, volu|", ["volume"]],
  ["play(:c4).synth(:fm, fx: [:rev|", ["reverb"]], ["play(:c4).synth(:drums)\nplay :kic|", []], ["play(:c4).synth(:drums).every(cycle: 2) { it }\nplay :kic|", []],
  ["synth :fm do\n  play(:c4).synth(:drums)\n  play :sna|", []], ["every(cycle: 2).synth(:drums) { play :kic|", []],
  ["play(:c4).synth(:dru|", []], ["every(cycle: 2).synth(:dru|", []], ["synth(:dru|", ["drums"]],
]);

cases("changes around plays, and their scale", [
  ["plu|", ["plus"]], ["rep|", ["repeat"]], ["rev|", ["reverse"]], ["play :c4, plu|", []], ["play choose(:c4, plu|", []],
  ["up(1, scale: [:d|", ["ds", "db"]], ["play(:c4).up(1, scale: [:c, :minor_p|", ["minor_pentatonic"]], ["plus(12) { pla|", ["play"]],
  ["play :c4 do\n  plus(12).re|", ["reverse", "repeat"]], ["play :c4 do\n  rep|", ["repeat"]], ["plus(12) do|", []], ["dow|", ["down"]],
]);

cases("a phrase, and the changes after it", [
  ["phr|", ["phrase"]], ["riff = phr|", ["phrase"]], ["riff = phrase { pl|", ["play", "plus"]], ["riff = phrase do\n  play :sn|", []],
  ["riff = phrase { play :c4 }\nplay(riff).re|", ["reverse", "repeat"]], ["riff = phrase { play :c4 }\nplay riff do\n  rep|", ["repeat"]],
  ["riff = phrase { play :c4 }\nplay riff do\n  every(cycle: 2).rev|", ["reverse"]], ["play riff, su|", ["sustain"]],
]);

cases("changes in the block of a play, and after its name", [
  ["play :c4 do\n  every(cycle: 2).re|", ["reverse", "repeat"]], ["play(:c4).every(cycle: 2) do\n  peek(of: 2).pl|", ["plus"]],
  ["play :c4,\n  :e4 do\n  every(cycle: 2) { it.up(1) }\n  sometimes.ro|", ["rotate"]], ["play :c4 do\n  every cycle: 2 do\n    maybe.pl|", ["plus"]],
  ["low = play(:c4)\nlow.ev|", ["every"]], ["low = play(:c4)\nlow.pl|", ["plus"]],
  ["play :c4\nevery(cycle: 2).re|", ["repeat", "reverse"]], ["play(:c4) { it.reverse }\nevery(cycle: 2).rot|", ["rotate"]], ["every(cycle: 2) { sometimes.pl|", ["plus"]], ["low = [:c4]\nlow.ev|", []],
]);
