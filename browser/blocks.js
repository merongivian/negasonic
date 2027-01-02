// Follows the blocks of a song's code, from what opens them to their `end` or }. It works in unfinished code too.
// A word after a dot doesn't count, except the ones that follow each other in a play: every(cycle: 4).peek(of: 3)
// And the ones with options, if they have brackets: shuffle(seed: 30)
export const TOKEN = /(?<skip>#.*|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\d[\w.]*|\.(?!(?:every|sometimes|maybe|peek|steps|rhythm|synth|fx)\b|(?:shuffle|sample|plus|minus|up|down|repeat|reverse|rotate|late)\()\w+|\brand\b(?!\()|::)|:(?<symbol>\w+)|(?<key>\w+):(?!:)|(?<word>\w+)|(?<line>\n)|(?<mark>[()[\]{},;])/g;
const NEEDS_END = ["if", "unless", "while", "until", "for", "case", "def", "begin", "class", "module"];

// The two words that open and close a block, if the cursor touches one: `do` and `end`, or `if` and `end`.
// Each is [from, to], as positions in the code.
export function pairAt(code, cursor) {
  const open = []; let loop = false;
  for (const { 0: text, groups: { word, line }, index } of code.matchAll(TOKEN)) {
    const place = [index, index + text.length], needsEnd = NEEDS_END.includes(word) && opens(code, index);
    if (needsEnd || (word === "do" && !loop)) open.push(place);
    if (needsEnd) loop = ["while", "until", "for"].includes(word);
    else if (word === "do" || line) loop = false;
    if (word !== "end") continue;
    const pair = [open.pop(), place];
    if (pair[0] && pair.some(([from, to]) => from <= cursor && cursor <= to)) return pair;
  }
}

// The lines to draw along the indentation: each goes from under the line that opens a block to above its end.
export function guidesIn(code) {
  const guides = [], open = []; let last = -1; // `last` is the last line with text
  const close = (column, to) => {
    while (open.length && open.at(-1).column >= column) {
      const guide = { ...open.pop(), to };
      if (guide.to >= guide.from && last >= guide.from) guides.push(guide);
    }
  };
  code.split("\n").forEach((text, number) => {
    const column = text.search(/\S/);
    if (column < 0) return;
    close(column, number - 1);
    open.push({ column, from: number + 1 });
    last = number;
  });
  close(0, last);
  return guides;
}

// The synth that plays the notes at the end of the code, from the synth around it. Without one, there is none.
// It follows the blocks: each `do`, `{`, `if` or `def` that hasn't ended yet, with the synth inside it.
export function synthAt(code) {
  const blocks = []; let next, before = {}, loop = false;
  const open = synth => { blocks.push(synth); next = undefined; };
  for (const { groups: token, index } of code.matchAll(TOKEN)) {
    const { word, mark, symbol, line } = token, inside = blocks.at(-1);
    if (word === "synth" && code[index - 1] !== ".") next = { name: null }; // after a dot, it changes notes that are there
    else if (next && symbol && (before.word === "synth" || before.mark === "(")) next.name = symbol;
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
