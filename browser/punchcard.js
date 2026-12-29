// Draws the punchcard of a cycle, with a row for each of its notes. As in Strudel, the line stays in the middle and the
// notes move past it: those that already played are on its left.
const BARS = 2; // how many it shows
const NAMES = 76, BAR = 232, WIDTH = NAMES + BARS * BAR, LINE = NAMES + BARS * BAR / 2, HIGHEST_CARD = 160; // in pixels
const FONT = 14, HIGHEST_ROW = 20, GRAY = "#7d8492"; // the code's font has 16 pixels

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
  Object.assign(pen, { font: `${FONT}px ui-monospace, Menlo, monospace`, textBaseline: "middle" });
  return { cycle, rows, row, height, pen, canvas };
}

// `now` is where the song is, in bars, and `playing` has the notes that sound.
export function drawCard({ cycle, rows, row, height, pen }, now, playing) {
  const sounding = new Set(playing.filter(({ track }) => track === cycle.track).map(({ note }) => note));
  const topOf = new Map(rows.map(({ note }, i) => [note, i * row]));
  pen.clearRect(0, 0, WIDTH, height);
  pen.fillStyle = GRAY;
  if (row >= FONT) rows.forEach(({ note, name }) => pen.fillText(name, 0, topOf.get(note) + row / 2, NAMES - 8));
  pen.save();
  pen.beginPath(); pen.rect(NAMES, 0, WIDTH - NAMES, height); pen.clip();
  turnsIn(cycle, now - BARS / 2, now + BARS / 2).forEach(turn => cycle.notes.forEach(({ at, length, note }) => {
    const start = turn.at + at, lit = now >= start && now < start + length && sounding.has(note);
    pen.globalAlpha = turn.waits ? 0.2 : 1;
    drawBox(pen, LINE + (start - now) * BAR, topOf.get(note) + 1, Math.max(length * BAR - 1, 2), Math.max(row - 2, 1), lit);
  }));
  pen.restore();
  pen.fillStyle = GRAY;
  pen.fillRect(LINE, 0, 1, height);
}

// White, and black with a white border while it sounds.
function drawBox(pen, left, top, width, height, lit) {
  pen.fillStyle = "white"; pen.fillRect(left, top, width, height);
  if (lit) { pen.fillStyle = "black"; pen.fillRect(left + 1, top + 1, width - 2, height - 2); }
}
