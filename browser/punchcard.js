// Draws the punchcard of a cycle, with a row for each of its notes. As in Strudel, the line stays in the middle and the
// notes move past it: those that already played are on its left.
const BARS = 2; // how many it shows
const WIDTH = 540, BAR = WIDTH / BARS, LINE = WIDTH / 2, NAMES = 76, HIGHEST_CARD = 160; // in pixels
const FONT = 14, HIGHEST_ROW = 20, GRAY = "#7d8492"; // the code's font has 16 pixels

// The turns of a cycle between two moments, with their notes, and whether it waits in them. Everything is in bars since the song started.
export function turnsIn({ bars, every, turns: played }, from, to) {
  const turns = [];
  for (let turn = Math.max(0, Math.floor(from / bars)); turn * bars < to; turn++) {
    turns.push({ at: turn * bars, waits: turn % every !== 0, notes: played[Math.floor(turn / every) % played.length] });
  }
  return turns;
}

// Its notes, each one once, from the highest to the lowest.
export const rowsOf = notes => [...new Map(notes.map(({ note, name }) => [note, { note, name }])).values()].sort((a, b) => b.note - a.note);

export function makeCard(cycle) {
  const all = cycle.turns.flat(), rows = rowsOf(all), row = Math.min(HIGHEST_ROW, HIGHEST_CARD / rows.length), height = Math.ceil(row * rows.length);
  const sharp = window.devicePixelRatio || 1, canvas = document.createElement("canvas"), pen = canvas.getContext("2d");
  Object.assign(canvas, { className: "punchcard", width: WIDTH * sharp, height: height * sharp });
  Object.assign(canvas.style, { width: `${WIDTH}px`, height: `${height}px` });
  pen.scale(sharp, sharp);
  Object.assign(pen, { font: `${FONT}px ui-monospace, Menlo, monospace`, textBaseline: "middle" });
  // The names go on the boxes if they fit in all of them, and if not, at the start of the rows. Thin rows have none.
  const fit = all.every(({ name, length }) => pen.measureText(name).width + 4 <= widthOf(length));
  return { cycle, rows, row, height, pen, canvas, names: row < FONT ? "none" : fit ? "on the boxes" : "on the left" };
}
const widthOf = length => Math.max(length * BAR - 1, 2);

// Whether a note is one of the skipped ones. Adding up bars can give a tiny difference.
export const isSkipped = ({ track, note, at }, skipped) => skipped.some(one => one.note === note && one.track === track && Math.abs(one.at - at) < 0.001);

// `now` is where the song is, in bars. `playing` has the notes that sound, and `skipped` those that `maybe` leaves out.
export function drawCard({ cycle, rows, row, height, pen, names }, now, playing, skipped) {
  const sounding = new Set(playing.filter(({ track }) => track === cycle.track).map(({ note }) => note));
  const topOf = new Map(rows.map(({ note }, i) => [note, i * row])), left = names === "on the left" ? NAMES : 0;
  pen.clearRect(0, 0, WIDTH, height);
  pen.fillStyle = GRAY;
  if (left) rows.forEach(({ note, name }) => pen.fillText(name, 0, topOf.get(note) + row / 2, NAMES - 8));
  pen.save();
  pen.beginPath(); pen.rect(left, 0, WIDTH - left, height); pen.clip();
  turnsIn(cycle, now - BARS / 2, now + BARS / 2).forEach(turn => turn.notes.forEach(({ at, length, note, name }) => {
    const start = turn.at + at, lit = now >= start && now < start + length && sounding.has(note);
    pen.globalAlpha = turn.waits || isSkipped({ track: cycle.track, note, at: start }, skipped) ? 0.2 : 1;
    drawBox(pen, LINE + (start - now) * BAR, topOf.get(note) + 1, widthOf(length), Math.max(row - 2, 1), lit, names === "on the boxes" ? name : "");
  }));
  pen.restore();
  pen.fillStyle = GRAY;
  pen.fillRect(LINE, 0, 1, height);
}

// White with black letters, and the opposite while it sounds.
function drawBox(pen, left, top, width, height, lit, name) {
  pen.fillStyle = "white"; pen.fillRect(left, top, width, height);
  if (lit) { pen.fillStyle = "black"; pen.fillRect(left + 1, top + 1, width - 2, height - 2); }
  pen.fillStyle = lit ? "white" : "black";
  pen.fillText(name, left + 2, top + height / 2);
}
