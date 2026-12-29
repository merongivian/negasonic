// Draws the punchcard of a cycle, with a row for each of its notes. As in Strudel, the line stays in the middle and the
// notes move past it: those that already played are on its left.
const BARS = 2; // how many it shows
const NAMES = 96, FONT = 22, SMALLEST_ROW = 20, HIGHEST_ROW = 32, HIGHEST_CARD = 224; // in pixels. Lower rows have no text
const GRAY = "#7d8492"; // as in the editor

// The turns of a cycle between two moments, and whether it waits in them. Everything is in bars since the song started.
export function turnsIn({ bars, every }, from, to) {
  const turns = [];
  for (let turn = Math.max(0, Math.floor(from / bars)); turn * bars < to; turn++) turns.push({ at: turn * bars, waits: turn % every !== 0 });
  return turns;
}

// Its notes, each one once, from the highest to the lowest.
export const rowsOf = notes => [...new Map(notes.map(({ note, name }) => [note, { note, name }])).values()].sort((a, b) => b.note - a.note);

export function makeCard(cycle, width) {
  const rows = rowsOf(cycle.notes), row = Math.min(HIGHEST_ROW, HIGHEST_CARD / rows.length), height = Math.ceil(row * rows.length), bar = width / BARS;
  const sharp = window.devicePixelRatio || 1, canvas = document.createElement("canvas"), pen = canvas.getContext("2d");
  Object.assign(canvas, { className: "punchcard", width: width * sharp, height: height * sharp });
  Object.assign(canvas.style, { width: `${width}px`, height: `${height}px` });
  pen.scale(sharp, sharp);
  Object.assign(pen, { font: `${FONT}px ui-monospace, Menlo, monospace`, textBaseline: "middle" });
  const notes = cycle.notes.map(note => {
    const long = Math.max(note.length * bar - 1, 2);
    return { ...note, long, top: rows.findIndex(one => one.note === note.note) * row, fits: row >= SMALLEST_ROW && pen.measureText(note.name).width + 4 <= long };
  });
  // The names that don't fit in their boxes go at the start of the row.
  const names = row < SMALLEST_ROW ? [] : [...new Map(notes.filter(({ fits }) => !fits).map(({ name, top }) => [name, top]))];
  return { cycle, notes, names, row, width, height, bar, pen, canvas };
}

// `now` is where the song is, in bars, and `playing` has the notes that sound.
export function drawCard({ cycle, notes, names, row, width, height, bar, pen }, now, playing) {
  const line = Math.round(width / 2), left = names.length ? NAMES : 0;
  const sounding = new Set(playing.filter(({ track }) => track === cycle.track).map(({ note }) => note));
  pen.clearRect(0, 0, width, height);
  pen.fillStyle = GRAY;
  names.forEach(([name, top]) => pen.fillText(name, 0, top + row / 2, NAMES - 8));
  pen.save();
  pen.beginPath(); pen.rect(left, 0, width - left, height); pen.clip();
  turnsIn(cycle, now - BARS / 2, now + BARS / 2).forEach(turn => notes.forEach(note => {
    const start = turn.at + note.at, lit = now >= start && now < start + note.length && sounding.has(note.note);
    pen.globalAlpha = turn.waits ? 0.2 : 1;
    drawBox(pen, note, line + (start - now) * bar, row, lit);
  }));
  pen.restore();
  pen.fillStyle = GRAY;
  pen.fillRect(line, 0, 1, height);
}

// White with black letters, and the opposite while it sounds.
function drawBox(pen, { name, long, top, fits }, left, row, lit) {
  const height = Math.max(row - 2, 1);
  pen.fillStyle = "white"; pen.fillRect(left, top + 1, long, height);
  if (lit) { pen.fillStyle = "black"; pen.fillRect(left + 1, top + 2, long - 2, height - 2); }
  pen.fillStyle = lit ? "white" : "black";
  if (fits) pen.fillText(name, left + 2, top + row / 2);
}
