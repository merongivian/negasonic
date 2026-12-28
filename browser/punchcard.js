// Draws the punchcard of a cycle: a row for each of its notes, and a line where the song is.
const COLORS = { analog: "#82aaff", drums: "#e3a6d8", fm: "#7fd1b9", fmx: "#b5d67a", generator: "#8fd3ff", kicker: "#ff8f7a", spectra_voice: "#d0b48f" };
const SOUNDING = "#ffcf3f", GRAY = "#7d8492", TEXT = "#f2f3f5", DARK = "#17181c"; // as in the editor
const NAMES = 48, WIDTH = 320, HIGHEST_ROW = 16, HIGHEST_CARD = 112;

// Where the line is, from 0 to 1, and whether the cycle waits for its turn. `bar` counts from the song's first one.
export function lineIn({ bars, every }, bar) {
  const turn = bar / bars;
  return { at: turn - Math.floor(turn), waits: Math.floor(turn) % every !== 0 };
}

// Its notes, each one once, from the highest to the lowest.
export const rowsOf = notes => [...new Map(notes.map(({ note, name }) => [note, { note, name }])).values()].sort((a, b) => b.note - a.note);

export function makeCard(cycle) {
  const rows = rowsOf(cycle.notes), row = Math.min(HIGHEST_ROW, HIGHEST_CARD / rows.length), height = Math.ceil(row * rows.length);
  const sharp = window.devicePixelRatio || 1, canvas = document.createElement("canvas"), pen = canvas.getContext("2d");
  Object.assign(canvas, { className: "punchcard", width: WIDTH * sharp, height: height * sharp });
  Object.assign(canvas.style, { width: `${WIDTH}px`, height: `${height}px` });
  pen.scale(sharp, sharp);
  return { cycle, rows, row, height, pen, canvas };
}

// `bar` is where the song is, or null when it's stopped, and `playing` has the notes that sound.
export function drawCard({ cycle, rows, row, height, pen }, bar, playing) {
  const line = bar === null || bar < 0 ? null : lineIn(cycle, bar), wide = (WIDTH - NAMES) / cycle.bars;
  const sounding = new Set(playing.filter(({ track }) => track === cycle.track).map(({ note }) => note));
  pen.clearRect(0, 0, WIDTH, height);
  pen.globalAlpha = line?.waits ? 0.25 : 1;
  pen.font = "11px ui-monospace, Menlo, monospace"; pen.textBaseline = "middle"; pen.fillStyle = GRAY;
  if (row >= 10) rows.forEach(({ name }, i) => pen.fillText(name, 0, (i + 0.5) * row, NAMES - 4));
  const rowOf = new Map(rows.map(({ note }, i) => [note, i]));
  cycle.notes.forEach(({ at, length, note, name }) => {
    const here = line && line.at * cycle.bars >= at && line.at * cycle.bars < at + length, lit = here && sounding.has(note);
    pen.fillStyle = lit ? SOUNDING : COLORS[cycle.synth];
    pen.globalAlpha = lit ? 1 : line?.waits ? 0.15 : 0.55;
    const left = NAMES + at * wide, top = rowOf.get(note) * row, width = Math.max(length * wide - 1, 2);
    pen.fillRect(left, top + 1, width, Math.max(row - 2, 1));
    if (row < 10 || pen.measureText(name).width + 6 > width) return; // the name is also at the start of the row
    pen.fillStyle = lit ? DARK : TEXT;
    pen.globalAlpha = line?.waits ? 0.25 : 1;
    pen.fillText(name, left + 3, top + row / 2);
  });
  pen.globalAlpha = 1; pen.fillStyle = GRAY;
  if (line) pen.fillRect(NAMES + line.at * (WIDTH - NAMES), 0, 1, height);
}
