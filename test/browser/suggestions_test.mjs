// What the editor suggests while typing. `|` is the cursor.
import test from "node:test"; import assert from "node:assert"; import { execFileSync } from "node:child_process";
import { suggest } from "../../browser/suggestions.js";

const words = JSON.parse(execFileSync("ruby", ["-Ilib", "-rnegasonic", "-rjson", "-e", "print JSON.generate(Negasonic::Editor::Words.new.to_h)"]));
const at = code => suggest(code.slice(0, code.indexOf("|")), words);
const names = code => at(code).items.map(item => item.name);
const cases = (about, list) => test(about, () => list.forEach(([code, expected]) => assert.deepEqual(names(code), expected, code)));

cases("names of synths, effects, scales and chords", [
  ["with_synth :f|", ["fm", "fmx"]],
  ["with_synth(:f|", ["fm", "fmx"]],
  ["with_fx :rev|", ["reverb"]],
  ["with_fx :eq, :rev|", ["reverb"]],
  ["play scale(:c4, :minor_p|", ["minor_pentatonic"]], ["play scale(:c4, semi|", ["semitones"]], ["play scale(:c4, semitones: [0, 2], num|", ["num_octaves"]],
  ["chord(:a3, :maj|", words.chords.filter(name => name.startsWith("maj") && name !== "maj")],
  ["play scale(:c4, :major), :minor_p|", []],
  ["play chord(:c4, :major), scale(:c4, :minor_p|", ["minor_pentatonic"]],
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
  ["cycle(expand: 2, |) do", ["every", "sustain", "maybe", "humanize", "punchcard", "attack", "release"]],
]);

const FX = words.effects, reverb = words.effect_options.reverb.map(option => option.name);

cases("the effects of a synth", [
  ["with_synth :analog, f|", ["fx", ...words.synth_options.analog.map(option => option.name).filter(name => name[0] === "f" && name !== "fx")]],
  ["with_synth :fm, fx: |", FX], ["with_synth :fm, fx: :|", FX], ["with_synth(:fm, fx: :rev|", ["reverb"]], ["with_synth(:fm, fx: rev|", ["reverb"]],
  ["with_synth :fm, fx: [|", FX], ["with_synth :fm, fx: [:|", FX], ["with_synth :fm, volume: 50, fx: [:eq, :rev|", ["reverb"]],
  ["with_synth :fm, fx: [:eq, rev|", ["reverb"]], ["with_synth :fm, fx: [:eq,\n  reverb: { we|", ["wet"]],
  ["with_synth :fm, fx: { |", FX], ["with_synth :fm, fx: { rev|", ["reverb"]], ["with_synth :fm, fx: { reverb: { |", reverb],
  ["with_synth :fm, fx: { reverb: { wet: 50, |", reverb.filter(name => name !== "wet")],
  ["with_synth :fm, fx: { reverb: { wet: 50 }, |", FX.filter(name => name !== "reverb")], ["with_synth :fm, fx: { :|", []],
  ["with_synth :fm, fx: [reverb: { wet: 50 }, :|", []], ["with_synth :fm, fx: [reverb: { wet: 50 }, |", FX.filter(name => name !== "reverb")],
  ["with_synth :fm, fx: [:eq] |", []], ["with_synth :fm, fx: :eq |", []], ["with_synth :fm, volume: |", []],
  ["with_synth :fm, fx: [:eq], vol|", ["volume"]], ["with_synth :fm, fx: { eq: {} }, fx|", []],
]);

test("an effect of a synth gets braces when it can have settings", () => {
  const text = code => at(code).items[0].text;
  assert.deepEqual([text("with_synth :fm, fx: rev|"), text("with_synth :fm, fx: [:rev|"), text("with_synth :fm, fx: [|")], [":reverb", ":reverb", ":amplifier"]);
  assert.deepEqual([text("with_synth :fm, fx: [rev|"), text("with_synth :fm, fx: { rev|")], ["reverb: {  }", "reverb: {  }"]);
});

test("every option, without the ones already there", () => {
  const reverb = words.effect_options.reverb.map(option => option.name);
  assert.deepEqual(names("with_fx reverb: { |"), reverb);
  assert.deepEqual(names("with_fx reverb: { wet: 50, dry: 1, |"), reverb.filter(name => name !== "wet" && name !== "dry"));
  assert.deepEqual(names("with_fx :reverb, wet: 50, |"), reverb.filter(name => name !== "wet"));
  assert.deepEqual(names("cycle(|"), ["expand", "every", "sustain", "maybe", "humanize", "punchcard", "attack", "release"]);
});

test("alternate suggests its notes right away, like chord", () => {
  const notes = [...words.notes.filter(name => name.endsWith("4")), "rest", "hold"], drums = [...words.drums, "rest", "hold"];
  ["play alternate(|", "play alternate(:|", "play :c4, alternate(:c4, |", "play alt(|", "play choose(|", "play stack(|", "play steps(|", "play maybe(|", "play alternate([|"].forEach(code => assert.deepEqual(names(code), notes, code));
  ["with_synth(:drums) { play alternate(|", "with_synth(:drums) { play alternate(:kick, :|"].forEach(code => assert.deepEqual(names(code), drums, code));
  assert.equal(at("play alternate(|").items[0].text, ":c4");
});

cases("settings that a name alone turns on", [
  ["cycle(:|", ["maybe", "humanize", "punchcard"]], ["cycle(:punchcard, :|", ["maybe", "humanize"]], ["cycle(:punchcard, ex|", ["expand"]],
  ["with_synth(:kicker, :no|", ["no_click"]], ["with_synth(:drums, :p|", ["punchcard"]], ["with_synth(:fm, pun|", ["punchcard"]], ["with_synth(:kicker, :no_click, wave|", ["waveform"]],
  ["with_fx(:reverb, :fr|", ["freeze"]], ["with_fx(:reverb, :freeze, we|", ["wet"]], ["with_fx(:delay, :reverb, :fr|", ["freeze"]],
  ["with_synth(:fm, fx: [:reverb, :fr|", ["freeze"]], ["with_fx(:wave_shaper, :dc|", ["dc_blocker"]],
]);

cases("alternate takes what play does", [
  ["with_synth(:drums) { play alternate(:ki|", ["kick"]],
  ["with_synth(:drums) { play :kick, alternate(:hat, [:sn|", ["snare"]],
  ["with_synth(:drums) { play alternate(:hat, :kick), :sn|", ["snare"]],
  ["with_synth(:drums) { play :kick, maybe(:sn|", ["snare"]], ["with_synth(:drums) { play maybe(:kick, :sn|", ["snare"]], ["with_synth(:drums) { play maybe([:kick, :sn|", ["snare"]], ["play may|", ["maybe"]], ["play ste|", ["steps"]], ["play steps(:c4, of|", ["of"]], ["play maybe(:c4, cha|", ["chance"]], ["every cy|", ["cycle"]], ["every cycle: 4, at|", ["at"]], ["play las|", []], ["sometimes cha|", ["chance"]], ["peek of|", ["of"]], ["play peek(:c4, at|", ["at"]], ["peek pa|", ["parts"]], ["play pe|", ["peek"]], ["with_synth(:drums) { play every(:sn|", ["snare"]], ["play eve|", ["every"]], ["play maybe(:c4, chance: |", []], ["alternate do|", []], ["alternate do\n  pla|", ["play"]], ["with_synth(:drums) do\n  choose do\n    play :sn|", ["snare"]], ["play maybe(:c4, chance: 0.8, cha|", []], ["play steps(:c4, of: |", []], ["play steps(:c4, of: 4, per|", []], ["play cho|", ["choose", "chord", "chord_degree"]],
  ["play alt|", ["alternate"]], ["with_synth(:drums) { play alt(:kick, :sn|", ["snare"]],
]);

const CHANGES = ["steps", "rhythm", "plus", "minus", "up", "down", "repeat", "maybe", "every", "sometimes", "peek"];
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
  ["play steps(:c4, of: sl|", ["slider"]], ["with_fx :reverb, wet: sl|", ["slider"]], ["play :c4, sustain: |", []],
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
  ["wi|", ["with_synth", "with_fx"]],
  ["with_fx(:eq) { pl|", ["play", "plus"]],
  ["with_synth :fm do\n  cy|", ["cycle"]],
  ["w|", []],
  ["play sc|", ["scale"]],
]);

const DRUMS = ["kick", "tom", "hat", "open_hat", "snare", "rest", "hold"], C = ["c4", "c3", "c5", "c2", "c6", "c1", "c7", "c8"];
const drums = code => [code + "play :|", DRUMS], notes = code => [code + "play :sna|", []];

cases("drums inside with_synth :drums, and notes everywhere else", [
  drums("with_synth :drums do\n  "), drums("with_synth(:drums) { "), drums("with_synth :drum_synth, volume: 50 do\n"),
  drums("with_synth :drums do\n  cycle do\n    play :kick\n    "), drums("with_synth :drums do\n  4.times { play :kick }\n  "),
  drums("with_synth :drums do\n  if rand > 0.5\n    play :hat\n  end\n  play :hat if rand > 0.5\n  "),
  drums("with_synth :drums do\n  beat = if true\n    1\n  end\n  def hit = 1\n  def two\n    2\n  end\n  while rand > 0.5 do\n    1\n  end\n  "),
  drums("with_synth :drums, fx: { reverb: { wet: 50 } } do\n  "), drums("with_synth(:drums, fx: [:eq, reverb: { wet: 50 }]) { "),
  drums("with_synth(:drums, fx: [{ eq: {} }]) { "), notes("with_synth(:fm, fx: { eq: {} }) { "),
  drums("with_synth :drums do\n  with_fx reverb: { wet: 50 } do\n    "), drums("with_synth :fm do\n  with_synth(:drums) { "),
  drums("with_synth :drums do\n  # end\n  puts 'end'\n  "),
  notes(""), notes("with_synth :fm do\n  "), notes("with_synth :drums do\n  play :kick\nend\n"), notes("with_synth(:drums) { play :kick }\n"),
  notes("with_synth(:drums) { with_synth(:fm) { "), notes("with_synth(sound) { "), notes("with_synth(:drums) { with_synth(sound) { "),
  ["with_synth(:drums) { play :kick, [:op|", ["open_hat"]],
  ["with_synth(:drums) { play :c|", []],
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
  ["with_synth(:fm) { play :c4, [:g4|", []],
  ["play :re|", ["rest"]],
  ["scale(:gs|", ["gs4", "gs3", "gs5", "gs2", "gs6", "gs1", "gs7", "gs8"]], ["scale(:re|", []],
  ["with_synth(:drums) { play scale(:gs|", ["gs4", "gs3", "gs5", "gs2", "gs6", "gs1", "gs7", "gs8"]],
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
  ["with_fx :reverb|", []], ["x or|", []],
  ["with_fx :reverb, wet: |", []], ["with_fx :reverb, wet: 5|", []],
  ["with_fx :reverb do\n  |", []], ["with_fx(:reverb) { |", []],
  ["# with_fx :re|", []], ["puts \"with_fx :re|", []], ["puts \"# with\"; with_fx :rev|", ["reverb"]],
  ["with_synth :nope, |", []],
  ["notes.wi|", []], ["wait..re|", []], ["x = wit|", ["with_synth", "with_fx"]],
  ["with_fx :reverb, wet: rand(|", ["seed"]],
]);

test("knows if a word needs finishing, because then Enter finishes it", () => {
  const started = code => at(code).started;
  assert.deepEqual([started("with_fx :rev|"), started("with_fx :filter|"), started("with_fx :eq, |")], [true, false, false]);
  assert.deepEqual(names("with_fx :filter|"), ["filter_pro"]);
});

test("an option isn't finished until it has its colon", () => {
  for (const [code, text] of [["with_synth :fm, fx|", "fx: "], ["with_fx :reverb, wet|", "wet: "], ["cycle(every|", "every: "], ["with_fx reverb|", "reverb: {  }"]]) {
    assert.deepEqual([at(code).items[0].text, at(code).started], [text, true], code);
  }
});

test("what gets replaced, and with what", () => {
  const { from, items: [wet] } = at("with_fx :reverb, we|");
  assert.deepEqual([from, wet.text, wet.about], [17, "wet: ", "0 to 256, normally 40"]);
  assert.deepEqual([at("with_fx :re|").from, at("with_fx :re|").items[0].text], [8, ":reverb"]);
  assert.deepEqual(at("with_fx re|").items[0].text, "reverb: {  }");
  assert.equal(at("wi|").items[0].text, "with_synth");
});

cases("the options of a play", [
  ["play :c4, su|", ["sustain"]], ["play :c4, sustain: 1, re|", ["release"]], ["play :c4, attack: 2, at|", []], ["with_synth(:fm) { play [:c4, :e4], rel|", ["release"]],
  ["play su|", []], ["play :c4, |", []], ["play :c4, sc|", ["scale"]], ["with_synth(:drums) { play :kick, re|", []], ["with_synth(:drums) { play :kick, su|", ["sustain"]],
]);

cases("the names of a value", [
  ["with_synth(:kicker, waveform: |", ["triangle", "square", "sin"]], ["with_synth(:kicker, waveform: :s|", ["square", "sin"]], ["with_synth :kicker, waveform: sq|", ["square"]],
  ["with_fx :vocal_filter, vowel1: |", ["a", "e", "i", "o", "u"]], ["with_fx reverb: { freeze: |", ["true", "false"]], ["with_synth(:fm, fx: { filter: { type: :n|", ["notch"]],
  ["with_synth(:kicker, waveform: :sin |", []], ["with_fx :reverb, wet: |", []], ["with_fx :reverb, freeze: true|", []],
  ["cycle(humanize: |", ["true", "false"]], ["cycle(expand: 2, humanize: t|", ["true"]], ["cycle(expand: |", []],
  ["cycle(punchcard: |", ["true", "false"]],
]);

cases("changes around plays, and their scale", [
  ["plu|", ["plus"]], ["rep|", ["repeat"]], ["play :c4, plu|", []], ["play choose(:c4, plu|", []],
  ["up(1, scale: [:d|", ["ds", "db"]], ["play(:c4).up(1, scale: [:c, :minor_p|", ["minor_pentatonic"]], ["plus(12) { pla|", ["play"]],
  ["play :c4 do\n  plus(12).re|", ["reverse", "repeat"]], ["play :c4 do\n  rep|", ["repeat"]], ["plus(12) do|", []], ["dow|", ["down"]],
]);

cases("changes in the block of a play, and after its name", [
  ["play :c4 do\n  every(cycle: 2).re|", ["reverse", "repeat"]], ["play(:c4).every(cycle: 2) do\n  peek(of: 2).pl|", ["plus"]],
  ["play :c4,\n  :e4 do\n  every(cycle: 2) { it.up(1) }\n  sometimes.ro|", ["rotate"]], ["play :c4 do\n  every cycle: 2 do\n    maybe.pl|", ["plus"]],
  ["low = play(:c4)\nlow.ev|", ["every"]], ["low = play(:c4)\nlow.pl|", ["plus"]],
  ["play :c4\nevery(cycle: 2).re|", ["repeat"]], ["play(:c4) { it.reverse }\nevery(cycle: 2).rot|", []], ["every(cycle: 2) { sometimes.pl|", ["plus"]], ["low = [:c4]\nlow.ev|", []],
]);
