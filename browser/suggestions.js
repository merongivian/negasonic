// Decides what the editor suggests: the words that fit at the cursor. It reads the code itself, and never runs it.
const TOKEN = /(?<skip>#.*|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\d[\w.]*|\.\w+|::)|:(?<symbol>\w+)|(?<key>\w+):(?!:)|(?<word>\w+)|(?<line>\n)|(?<mark>[()[\]{},;])/g;
const METHOD = /(?<object>[)\]]|\b[a-z_]\w*|\b\d+)\.(?<start>[a-z_]*)$/;
const TYPING = /(?<![\w.])(?<colon>:?)(?<start>[a-z_]\w*|)$/i;
const CALLS = ["with_synth", "with_fx", "cycle", "play", "scale", "chord", "chord_degree"];
const TAKES_EFFECTS = ["with_fx", "fx list", "fx settings"]; // the last two are with_synth's fx: [ ] and fx: { }

// The call that the cursor is in, with its names and options so far: `with_fx :reverb, wet: 50, ` is
// { call: "with_fx", names: ["reverb"], keys: ["wet"], commas: 2 }
function callAt(code) {
  const nothing = () => ({ call: null, names: [], keys: [], key: null, commas: 0 });
  const outer = []; let here = nothing(), before = {};
  for (const { groups: token } of code.matchAll(TOKEN)) {
    const { symbol, key, word, mark, line } = token;
    if (symbol) here.names.push(symbol);
    if (key) { here.keys.push(key); here.key = key; }
    if (CALLS.includes(word)) here = { ...nothing(), call: word, inBrackets: here.inBrackets, around: here };
    if (mark === ",") { here.commas++; here.key = null; }
    if (mark === ";" || word === "do" || (line && before.mark !== "," && !here.inBrackets)) here = nothing();
    if (mark && "([{".includes(mark)) {
      const itsBrackets = mark === "(" && here.call && before.word === here.call;
      outer.push(itsBrackets ? here.around : here);
      if (itsBrackets) here = { ...here, inBrackets: true };
      else if (mark === "[" && here.call === "play") here = { ...here, inBrackets: true };
      else if (before.key === "fx" && here.call === "with_synth") here = { ...nothing(), call: mark === "[" ? "fx list" : "fx settings", inBrackets: true };
      else if (mark === "{" && before.key && TAKES_EFFECTS.includes(here.call)) here = { ...nothing(), call: "effect", names: [before.key], inBrackets: true };
      else here = nothing();
    }
    if (mark && ")]}".includes(mark)) here = outer.pop() ?? nothing();
    if (!line || before.mark !== ",") before = token;
  }
  return here;
}

// The synth that plays the notes at the end of the code, from the with_synth around it. Without one, there is none.
// It follows the blocks: each `do`, `{`, `if` or `def` that hasn't ended yet, with the synth inside it.
const NEEDS_END = ["if", "unless", "while", "until", "for", "case", "def", "begin"];
function synthAt(code) {
  const blocks = []; let next, before = {}, loop = false;
  const open = synth => { blocks.push(synth); next = undefined; };
  for (const { groups: token, index } of code.matchAll(TOKEN)) {
    const { word, mark, symbol, line } = token, inside = blocks.at(-1);
    if (word === "with_synth") next = { name: null };
    else if (next && symbol && (before.word === "with_synth" || before.mark === "(")) next.name = symbol;
    if (word === "do" && !loop) open(next ? next.name : inside);
    if (word === "do" || line) loop = false;
    if (mark === "{") {
      if (before.key || "[,(".includes(before.mark ?? "no")) blocks.push(inside); // settings, not a block
      else open(next ? next.name : inside);
    }
    if (NEEDS_END.includes(word) && opens(code, index)) { open(inside); loop = ["while", "until", "for"].includes(word); }
    if (word === "end" || mark === "}") blocks.pop();
    before = token;
  }
  return blocks.at(-1);
}
// `play :c4 if x` and `def hit = 1` have no `end`.
function opens(code, index) {
  const start = code.slice(code.lastIndexOf("\n", index - 1) + 1, index), rest = code.slice(index);
  return /(^|[=(;|{]|\bdo)\s*$/.test(start) && !/^def\s+[\w.?!]+(\([^)]*\))?\s*=/.test(rest);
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
const VALUES = { scale: ["notes", "scales"], chord: ["notes", "chords"], chord_degree: ["degrees", "notes", "scales"] };
const OPTIONS_FROM = { scale: 2, chord: 2, chord_degree: 4 }; // chord_degree's fourth is how many notes, a number
function valuesOf({ call, commas }, start, words) {
  const kind = VALUES[call][commas], list = words[kind] ?? [];
  return named(kind === "notes" && !start ? list.filter(name => name.endsWith("4")) : list); // all the notes are too many
}
const isDrums = synth => synth === "drums" || synth === "drum_synth";

function afterColon(here, start, words, code) {
  const { call, commas } = here;
  if (call === "with_synth") return commas === 0 ? named(words.synths) : [];
  if (call === "with_fx" || (call === "fx list" && !here.keys.length)) return named(words.effects);
  if (VALUES[call]) return valuesOf(here, start, words);
  if (call !== "play") return [];
  const drums = isDrums(synthAt(code));
  return drums || start ? [...named([...(drums ? words.drums : words.notes), ...words.rests]), ...SHORT] : [];
}

function withoutColon(here, start, words) {
  const { call, names, keys, commas } = here;
  const free = list => (list ?? []).filter(({ name }) => !keys.includes(name)).map(option);
  if (call === "cycle") return free(words.cycle_options);
  if (call === "effect") return free(words.effect_options[names[0]]);
  if (call === "with_synth" && commas > 0) return free(words.synth_options[names[0]]);
  if (call === "fx list" && !start && !keys.length) return named(words.effects);
  if (call === "fx list" || call === "fx settings") return words.effects.filter(name => !keys.includes(name)).map(effect);
  if (call === "with_fx") {
    const own = words.effect_options[names[0]] ?? [], alone = names.length === 1 && keys.every(key => own.some(({ name }) => name === key));
    const effects = start && !(alone && keys.length) ? words.effects.filter(name => !keys.includes(name)).map(effect) : [];
    return alone && commas > 0 ? [...free(own), ...effects] : effects;
  }
  if (VALUES[call]) {
    if (commas >= OPTIONS_FROM[call]) return free(words.note_options[call]);
    // A word in place of a note could be a variable or another call, so only the names of scales and chords go on.
    if (!start || ["scales", "chords"].includes(VALUES[call][commas])) return valuesOf(here, start, words);
  }
  return start.length > 1 ? plain(words.methods) : [];
}

const plain = list => list.map(({ name, about }) => ({ name, about, text: name }));

// After a dot: what a list can do, or `times` for a number. A name could be anything, so it needs a letter first.
function afterDot(object, start, words) {
  if (/^\d/.test(object)) return start ? [{ name: "times", text: "times", about: "repeats a block" }] : [];
  return start || /[)\]]/.test(object) ? plain(words.list_methods) : [];
}

// What to suggest after `code`, the code before the cursor. The chosen one's text goes from `from` to the cursor.
// `started` is whether a word is there that needs finishing.
export function suggest(code, words) {
  const nothing = { from: code.length, items: [], started: false };
  if (inText(code)) return nothing;
  const method = METHOD.exec(code);
  if (method) return choose(afterDot(method.groups.object, method.groups.start, words), method.groups.start, code.length - method.groups.start.length);
  const typing = TYPING.exec(code);
  if (!typing) return nothing;
  const { colon, start } = typing.groups, before = code.slice(0, typing.index), here = callAt(before);
  if (here.call === "with_synth" && /\bfx:\s*$/.test(before)) return choose(named(words.effects), start, typing.index);
  if (here.key) return nothing;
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
