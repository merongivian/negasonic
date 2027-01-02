// Decides what the editor suggests: the words that fit at the cursor. It reads the code itself, and never runs it.
import { TOKEN, synthAt } from "./blocks.js";

const METHOD = /(?<object>[)\]}]|\b[a-z_]\w*|\b\d+)\.(?<start>[a-z_]*)$/;
// Conditions that can follow each other: every(cycle: 4).peek(of: 3) { }. After a play, or after its notes in `it`, there can be more.
const CHANGES = ["every", "sometimes", "maybe", "peek", "steps", "rhythm"], AFTER_PLAY = [...CHANGES, "stack", "synth", "fx"];
const TYPING = /(?<![\w.])(?<colon>:?)(?<start>[a-z_]\w*|)$/i;
const AROUND_NOTES = ["alternate", "alt", "choose", "stack", "steps", "maybe", "every", "sometimes", "peek"], TAKES_NOTES = ["play", ...AROUND_NOTES];
const ONLY_OPTIONS = ["freeze", "shuffle", "sample", "rand", "up", "down", "repeat", "rhythm"]; // for which nothing else is suggested
const EACH_PLAY = ["plus", "minus", "up", "down", "repeat", "reverse", "shuffle", "rotate", "late"]; // as in reverse(:each) { play :c4, :e4 }
const CALLS = ["synth", "fx", "cycle", ...ONLY_OPTIONS, ...TAKES_NOTES, "scale", "chord", "chord_degree", ...EACH_PLAY];
const AROUND_PLAYS = ["plus", "minus", "up", "down", "repeat", "reverse", "shuffle", "rotate", "late", "synth", "fx"];
const TAKES_EFFECTS = ["fx", "fx list", "fx settings"]; // the last two are synth's fx: [ ] and fx: { }

// The call that the cursor is in, with its names and options so far: `fx :reverb, wet: 50, ` is
// { call: "fx", names: ["reverb"], keys: ["wet"], commas: 2 }
function callAt(code) {
  const nothing = () => ({ call: null, names: [], keys: [], key: null, commas: 0 });
  const outer = []; let here = nothing(), before = {};
  for (const { groups: token, index } of code.matchAll(TOKEN)) {
    const { symbol, key, word, mark, line } = token;
    if (symbol) here.names.push(symbol);
    if (key) { here.keys.push(key); here.key = key; }
    const afterDot = code[index - 1] === ".";
    if (CALLS.includes(word)) here = { ...nothing(), call: word, inBrackets: here.inBrackets, around: here, afterDot, index };
    if (mark === ",") { here.commas++; here.key = null; }
    if (mark === ";" || word === "do" || (line && before.mark !== "," && !here.inBrackets)) here = nothing();
    if (mark && "([{".includes(mark)) {
      const itsBrackets = mark === "(" && here.call && before.word === here.call;
      outer.push(itsBrackets ? here.around : here);
      if (itsBrackets) here = { ...here, inBrackets: true };
      else if (mark === "[" && before.key === "scale") here = { ...nothing(), call: "scale option", inBrackets: true }; // up(1, scale: [:c, :major])
      else if (mark === "[" && TAKES_NOTES.includes(here.call)) here = { ...here, commas: 0, inBrackets: true };
      else if (before.key === "fx" && here.call === "synth") here = { ...nothing(), call: mark === "[" ? "fx list" : "fx settings", inBrackets: true };
      else if (mark === "{" && before.key && TAKES_EFFECTS.includes(here.call)) here = { ...nothing(), call: "effect", names: [before.key], inBrackets: true };
      else here = nothing();
    }
    if (mark && ")]}".includes(mark)) here = outer.pop() ?? nothing();
    if (!line || before.mark !== ",") before = token;
  }
  return here;
}

// Whether the code ends inside a string or a comment.
function inText(code) {
  const line = code.slice(code.lastIndexOf("\n") + 1).replace(/"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'/g, "");
  return /["'#]/.test(line);
}

const named = list => list.map(name => ({ name, text: ":" + name }));
const option = ({ name, about }) => ({ name, about, text: name + ": " });
const effect = name => ({ name, text: name + ": {  }", about: "effect" });

const SHORT = ["r", "h"].map(name => ({ name, hidden: true })); // for :rest and :hold. Finished words, but not worth suggesting
// What each value of scale, chord and chord_degree can be, in order.
const VALUES = { scale: ["notes", "scales"], "scale option": ["letters", "scales"], chord: ["notes", "chords"], chord_degree: ["degrees", "notes", "scales"] };
const OPTIONS_FROM = { scale: 2, chord: 2, chord_degree: 4 }; // chord_degree's fourth is how many notes, a number
const notesFor = (start, words) => start ? words.notes : words.notes.filter(name => name.endsWith("4")); // all of them are too many
function valuesOf({ call, commas }, start, words) {
  const kind = VALUES[call][commas];
  if (kind === "letters") return named(notesFor("", words).map(name => name.slice(0, -1)));
  return named(kind === "notes" ? notesFor(start, words) : words[kind] ?? []);
}
// What a play or an alternate can play.
const playable = (start, words, code) => [...named([...(isDrums(synthAt(code)) ? words.drums : notesFor(start, words)), ...words.rests]), ...SHORT];
// Notes can't change to drums, or drums to another synth.
const synthsFor = ({ afterDot }, words, code) => afterDot ? words.synths.filter(name => isDrums(name) === isDrums(synthAt(code))) : words.synths;
const isDrums = synth => synth === "drums" || synth === "drum_synth";

// The settings that their name alone turns on, such as :punchcard. The name of an effect is always the effect.
const onOrOff = (options, { names }, words) => (options ?? []).filter(({ name, values }) => values?.[0] === true && !names.includes(name) && !words.effects.includes(name))
  .map(({ name, about }) => ({ name, about, text: ":" + name }));
const effectsIn = ({ names }, words) => names.filter(name => words.effects.includes(name));

function afterColon(here, start, words, code) {
  const { call, commas } = here, each = here.afterDot && commas && aroundPlays(here, code) ? named(["each"]) : [];
  if (call === "cycle") return onOrOff(words.cycle_options, here, words);
  if (call === "synth") return commas === 0 ? named(synthsFor(here, words, code)) : [...onOrOff(words.synth_options[here.names[0]], here, words), ...each];
  if (call === "fx" || (call === "fx list" && !here.keys.length)) {
    return [...named(words.effects), ...onOrOff(words.effect_options[effectsIn(here, words).at(-1)], here, words), ...each];
  }
  if (VALUES[call]) return valuesOf(here, start, words);
  if (EACH_PLAY.includes(call)) return aroundPlays(here, code) ? named(["each"]) : [];
  if (AROUND_NOTES.includes(call)) return playable(start, words, code);
  return call === "play" && (start || isDrums(synthAt(code))) ? playable(start, words, code) : [];
}

function withoutColon(here, start, words, code) {
  const { call, names, keys, commas } = here;
  const free = list => (list ?? []).filter(({ name }) => !keys.includes(name) && !names.includes(name)).map(option);
  const inNotes = () => plain(words.methods).filter(({ name }) => ![...AROUND_PLAYS, "palindrome"].includes(name));
  // SunVox's drums have no attack and release.
  if (call === "play" && commas > 0 && start.length > 1) return [...free(words.play_options).filter(({ name }) => name === "sustain" || !isDrums(synthAt(code))), ...inNotes()];
  if (AROUND_NOTES.includes(call) && !start) return playable(start, words, code);
  if (AROUND_NOTES.includes(call) && words.note_options[call] && start.length > 1) return [...free(words.note_options[call]), ...inNotes().filter(({ name }) => !words.note_options[call].some(option => option.name === name))];
  if (call === "cycle") return free(words.cycle_options);
  if (ONLY_OPTIONS.includes(call)) return free(words.note_options[call]);
  if (call === "effect") return free(words.effect_options[names[0]]);
  if (call === "synth" && commas > 0) return free(words.synth_options[names[0]]);
  if (call === "fx list" && !start && !keys.length) return named(words.effects);
  if (call === "fx list" || call === "fx settings") return words.effects.filter(name => !keys.includes(name)).map(effect);
  if (call === "fx") {
    const own = words.effect_options[names[0]] ?? [], alone = effectsIn(here, words).length === 1 && keys.every(key => own.some(({ name }) => name === key));
    const effects = start && !(alone && keys.length) ? words.effects.filter(name => !keys.includes(name)).map(effect) : [];
    return alone && commas > 0 ? [...free(own), ...effects] : effects;
  }
  if (VALUES[call]) {
    if (commas >= OPTIONS_FROM[call]) return free(words.note_options[call]);
    if (start && call === "scale" && commas === 1) return [...valuesOf(here, start, words), ...free(words.note_options.own_scale)];
    // A word in place of a note could be a variable or another call, so only the names of scales and chords go on.
    if (!start || ["scales", "chords"].includes(VALUES[call][commas])) return valuesOf(here, start, words);
  }
  if (start.length < 2) return [];
  if (TAKES_NOTES.includes(call)) return inNotes();
  return plain(words.methods).filter(({ name }) => name !== "palindrome" || startOf(code).inPlay); // it can't go around plays
}

// What a setting can be, if its values have names: :saw for a waveform, or true and false.
function valuesFor({ call, names, key }, words) {
  const options = call === "cycle" ? words.cycle_options : (call === "synth" ? words.synth_options : words.effect_options)[names[0]] ?? [];
  const values = options.find(({ name }) => name === key)?.values ?? [];
  return values.map(value => typeof value === "string" ? { name: value, text: ":" + value } : { name: String(value), text: String(value) });
}

const plain = list => list.map(({ name, about }) => ({ name, about, text: name }));

// The code without the line breaks and comments before a dot, so that what each line changes is next to what it follows.
const joined = code => code.replace(/(?:[ \t]*(?:#.*)?\n)+[ \t]*(?=\.[a-z_]*(?:\W|$))/g, "");

// The word that the last chain of dots starts with: play for `play(:c4).every(cycle: 2) { it.reverse }`, and [ for a list.
// `inPlay` is whether it is in the block of a play, where each line is a change.
function startOf(code) {
  const outer = []; let start = null, before = 0, play = false, inPlay = false, last = "";
  for (const { 0: text, index } of code.matchAll(/#.*|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\.\w+|:?\w+|\S|\n/g)) {
    if (/^[([{]$|^do$/.test(text)) {
      outer.push({ start: /^[([]$/.test(text) && before !== index ? text : start, play, inPlay });
      if (/^({|do)$/.test(text)) inPlay ||= play;
      start = null;
    }
    else if (/^[)\]}]$|^end$/.test(text)) ({ start, play, inPlay } = outer.pop() ?? { start: null, play: false, inPlay: false });
    else if (!/^\.\w/.test(text)) start = /^\w/.test(text) ? text : null;
    if (text === "play") play = true;
    if (text === ";" || (text === "\n" && last !== ",")) play = false;
    before = /\w$/.test(text) ? index + text.length : -1;
    last = text;
  }
  return { start, inPlay };
}

// After a dot: what a list can do, or `times` for a number. A name could be anything, so it needs a letter first.
function afterDot(object, start, words) {
  if (/^\d/.test(object)) return start ? [{ name: "times", text: "times", about: "repeats a block" }] : [];
  return start || /[)\]]/.test(object) ? plain(words.list_methods) : [];
}

// Whether a change is for several plays: those in its block, or those of a phrase before it.
function aroundPlays({ index, afterDot }, code) {
  const played = [...code.slice(0, index).matchAll(/\bplay[ (]+(\w+)/g)].at(-1);
  if (played && new RegExp(`\\b${played[1]}\\s*=\\s*phrase\\b`).test(code)) return true;
  const { start, inPlay } = startOf(joined(code.slice(0, index)).replace(/\.$/, ""));
  return !inPlay && (!afterDot || CHANGES.includes(start));
}

// What to suggest after `code`, the code before the cursor. The chosen one's text goes from `from` to the cursor.
// `started` is whether a word is there that needs finishing.
export function suggest(code, words) {
  const nothing = { from: code.length, items: [], started: false };
  if (inText(code)) return nothing;
  const line = joined(code), method = METHOD.exec(line);
  if (method) {
    const { object, start } = method.groups, { start: first, inPlay } = startOf(line.slice(0, line.length - start.length - 1));
    const changes = plain(words.methods).filter(({ name }) => AFTER_PLAY.includes(name)), from = code.length - start.length;
    const ofAPlay = first === "play" || first === "it" || (inPlay && [...CHANGES, ...AROUND_PLAYS].includes(first)) || [...line.matchAll(/\b(\w+)\s*=\s*play\b/g)].some(([, name]) => name === first);
    if (!ofAPlay && CHANGES.includes(first)) return choose(plain(words.methods).filter(({ name }) => [...CHANGES, ...AROUND_PLAYS].includes(name)), start, from);
    const methods = afterDot(object, start, words);
    if (!ofAPlay) return choose(methods, start, from);
    return choose([...changes, ...plain(words.list_methods).filter(({ name }) => name !== "each" && !CHANGES.includes(name))], start, from);
  }
  const typing = TYPING.exec(code);
  if (!typing) return nothing;
  if (typing.groups.start === "do") return nothing; // and not `down`, because Enter would choose it
  const { colon, start } = typing.groups, before = code.slice(0, typing.index), here = callAt(before);
  if (here.call === "synth" && /\bfx:\s*$/.test(before)) return choose(named(words.effects), start, typing.index);
  const slider = start.length > 1 ? plain(words.methods).filter(({ name }) => name === "slider") : []; // any option can have one
  if (here.key) return new RegExp(`\\b${here.key}:\\s*$`).test(before) ? choose([...valuesFor(here, words), ...slider], start, typing.index) : nothing;
  return choose((colon ? afterColon : withoutColon)(here, start, words, before), start, typing.index);
}

// Of the words that fit, the ones that match what is typed.
function choose(fitting, start, from) {
  const isOption = ({ text }) => text?.includes(": "); // not finished until it has its colon
  const finished = fitting.some(word => word.name === start && !isOption(word));
  let items = fitting.filter(word => !word.hidden && word.name.startsWith(start) && (word.name !== start || isOption(word)));
  items.sort((a, b) => (b.name === start) - (a.name === start));
  // An option can also be found by the middle of its name: reso finds f_resonance.
  if (!items.length && !finished && start.length > 1) items = fitting.filter(({ name, text }) => name.includes(start) && text?.endsWith(": "));
  return { from, items, started: start !== "" && !finished };
}
