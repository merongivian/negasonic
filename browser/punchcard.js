// Draws the punchcard of a cycle, with a row for each of its notes. As in Strudel, the line stays in the middle and the
// notes move past it: those that already played are on its left.
const BARS = 2; // how many it shows
const NAMES = 48, BAR = 280, WIDTH = NAMES + BARS * BAR, LINE = NAMES + BARS * BAR / 2, HIGHEST_ROW = 16, HIGHEST_CARD = 112; // in pixels
const GRAY = "#7d8492"; // as in the editor

// The turns of a cycle between two moments, and whether it waits in them. Everything is in bars since the song started.
export function turnsIn({ bars, every }, from, to) {
  const turns = [];
  for (let turn = Math.max(0, Math.floor(from / bars)); turn * bars < to; turn++) turns.push({ at: turn * bars, waits: turn % every !== 0 });
  return turns;
}

// Its notes, each one once, from the highest to the lowest.
export const rowsOf = notes => [...new Map(notes.map(({ note, name }) => [note, { note, name }])).values()].sort((a, b) => b.note - a.note);

export function makeCard(cycle) {
  const rows = rowsOf(cycle.notes), row = Math.min(HIGHEST_ROW, HIGHEST_CARD / rows.length), height = Math.ceil(row * rows.length);
  const sharp = window.devicePixelRatio || 1, canvas = document.createElement("canvas"), pen = canvas.getContext("2d");
  Object.assign(canvas, { className: "punchcard", width: WIDTH * sharp, height: height * sharp });
  Object.assign(canvas.style, { width: `${WIDTH}px`, height: `${height}px` });
  pen.scale(sharp, sharp);
  Object.assign(pen, { font: "11px ui-monospace, Menlo, monospace", textBaseline: "middle" });
  const notes = cycle.notes.map(note => {
    const width = Math.max(note.length * BAR - 1, 2);
    return { ...note, width, top: rows.findIndex(one => one.note === note.note) * row, fits: row >= 10 && pen.measureText(note.name).width + 6 <= width };
  });
  // The names that don't fit in their boxes go at the start of the row.
  const names = row < 10 ? [] : [...new Map(notes.filter(({ fits }) => !fits).map(({ name, top }) => [name, top]))];
  return { cycle, notes, names, row, height, pen, canvas };
}

// `bar` is where the song is, and `playing` has the notes that sound.
export function drawCard({ cycle, notes, names, row, height, pen }, bar, playing) {
  const sounding = new Set(playing.filter(({ track }) => track === cycle.track).map(({ note }) => note));
  pen.clearRect(0, 0, WIDTH, height);
  pen.fillStyle = GRAY;
  names.forEach(([name, top]) => pen.fillText(name, 0, top + row / 2, NAMES - 4));
  pen.save();
  pen.beginPath(); pen.rect(NAMES, 0, WIDTH - NAMES, height); pen.clip();
  turnsIn(cycle, bar - BARS / 2, bar + BARS / 2).forEach(turn => notes.forEach(note => {
    const start = turn.at + note.at, lit = bar >= start && bar < start + note.length && sounding.has(note.note);
    pen.globalAlpha = turn.waits ? 0.2 : 1;
    drawBox(pen, note, LINE + (start - bar) * BAR, row, lit);
  }));
  pen.restore();
  pen.fillStyle = GRAY;
  pen.fillRect(LINE, 0, 1, height);
}

// White with black letters, and the opposite while it sounds.
function drawBox(pen, { name, width, top, fits }, left, row, lit) {
  const height = Math.max(row - 2, 1);
  pen.fillStyle = "white"; pen.fillRect(left, top + 1, width, height);
  if (lit) { pen.fillStyle = "black"; pen.fillRect(left + 1, top + 2, width - 2, height - 2); }
  pen.fillStyle = lit ? "white" : "black";
  if (fits) pen.fillText(name, left + 3, top + row / 2);
}
