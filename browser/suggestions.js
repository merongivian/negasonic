// Decides what the editor suggests: the words that fit at the cursor. It reads the code itself, and never runs it.
const TOKEN = /(?<skip>#.*|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\d[\w.]*|\.\w+|::)|:(?<symbol>\w+)|(?<key>\w+):(?!:)|(?<word>\w+)|(?<line>\n)|(?<mark>[()[\]{},;])/g;
const TYPING = /(?<![\w.])(?<colon>:?)(?<start>[a-z_]\w*|)$/i;
const CALLS = ["with_synth", "with_fx", "cycle", "play", "scale", "chord", "chord_degree"];

// The call that the cursor is in, with its names and options so far: `with_fx :reverb, wet: 50, ` is
// { call: "with_fx", names: ["reverb"], keys: ["wet"], commas: 2 }
function callAt(code) {
  const nothing = () => ({ call: null, names: [], keys: [], key: null, commas: 0 });
  const outer = []; let here = nothing(), before = {};
  for (const { groups: token } of code.matchAll(TOKEN)) {
    const { symbol, key, word, mark, line } = token;
    if (symbol) here.names.push(symbol);
    if (key) { here.keys.push(key); here.key = key; }
    if (CALLS.includes(word)) here = { ...nothing(), call: word, inBrackets: here.inBrackets };
    if (mark === ",") { here.commas++; here.key = null; }
    if (mark === ";" || word === "do" || (line && before.mark !== "," && !here.inBrackets)) here = nothing();
    if (mark && "([{".includes(mark)) {
      outer.push(here);
      if (mark === "(" && before.word === here.call) here = { ...here, inBrackets: true };
      else if (mark === "[" && here.call === "play") here = { ...here, inBrackets: true };
      else if (mark === "{" && before.key && here.call === "with_fx") here = { ...nothing(), call: "effect", names: [before.key], inBrackets: true };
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

function afterColon({ call, names, commas }, start, words) {
  if (call === "with_synth") return commas === 0 ? named(words.synths) : [];
  if (call === "with_fx") return named(words.effects);
  if (call === "scale" || call === "chord") return commas === 1 ? named(words[call + "s"]) : [];
  if (call === "chord_degree") return commas === 2 ? named(words.scales) : [];
  return call === "play" && start.length > 1 ? named(words.notes) : [];
}

function withoutColon({ call, names, keys, commas }, start, words) {
  const free = list => (list ?? []).filter(({ name }) => !keys.includes(name)).map(option);
  if (call === "cycle") return free(words.cycle_options);
  if (call === "effect") return free(words.effect_options[names[0]]);
  if (call === "with_synth" && commas > 0) return free(words.synth_options[names[0]]);
  if (call === "with_fx") {
    const own = words.effect_options[names[0]] ?? [], alone = names.length === 1 && keys.every(key => own.some(({ name }) => name === key));
    const effects = start && !(alone && keys.length) ? words.effects.filter(name => !keys.includes(name)).map(effect) : [];
    return alone && commas > 0 ? [...free(own), ...effects] : effects;
  }
  return start.length > 1 ? words.methods.map(({ name, about }) => ({ name, about, text: name })) : [];
}

// What to suggest after `code`, the code before the cursor. The chosen one's text goes from `from` to the cursor.
// `started` is whether a word is there that needs finishing.
export function suggest(code, words) {
  const typing = TYPING.exec(code), nothing = { from: code.length, items: [], started: false };
  if (!typing || inText(code)) return nothing;
  const { colon, start } = typing.groups, here = callAt(code.slice(0, typing.index));
  if (here.key) return nothing;
  const fitting = (colon ? afterColon : withoutColon)(here, start, words);
  const finished = fitting.some(({ name }) => name === start);
  let items = fitting.filter(({ name }) => name.startsWith(start) && name !== start);
  // An option can also be found by the middle of its name: reso finds f_resonance.
  if (!items.length && !finished && start.length > 1) items = fitting.filter(({ name, text }) => name.includes(start) && text.endsWith(": "));
  return { from: typing.index, items, started: start !== "" && !finished };
}
