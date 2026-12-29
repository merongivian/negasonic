// Draws the punchcard of a cycle or a synth, with a row for each of its notes. As in Strudel, the line stays in the middle and the
// notes move past it: those that already played are on its left.
const BARS = 2; // how many it shows
// All the pictures have the same size and the line in the same place, so that they can be compared. NAMES is the room on the left, and
// GAP is between a name there and the boxes.
const WIDTH = 540, HEIGHT = 80, BAR = WIDTH / BARS, LINE = WIDTH / 2, NAMES = 52, GAP = 6; // in pixels
const FONT = 14, SMALLEST = 9, GRAY = "#7d8492"; // the code's font has 16 pixels

// Its notes, each one once, from the highest to the lowest.
export const rowsOf = notes => [...new Map(notes.map(({ note, name }) => [note, { note, name }])).values()].sort((a, b) => b.note - a.note);

// How high the rows are and how big the text is. The names go on the boxes if they fit there, and if not, on the left.
// `textWidth` tells how wide a name is with the normal FONT.
export function layoutOf(notes, textWidth) {
  const rows = rowsOf(notes), row = HEIGHT / rows.length, biggest = Math.min(FONT, row * 0.8);
  const onBoxes = FONT * Math.min(...notes.map(({ name, length }) => (widthOf(length) - 4) / textWidth(name)));
  const onLeft = FONT * Math.min(...rows.map(({ name }) => (NAMES - GAP) / textWidth(name)));
  const inside = onBoxes >= Math.min(SMALLEST, biggest);
  return { rows, row, inside, font: Math.min(biggest, inside ? onBoxes : onLeft) };
}

export function makeCard(notes) {
  const sharp = window.devicePixelRatio || 1, canvas = document.createElement("canvas"), pen = canvas.getContext("2d");
  Object.assign(canvas, { className: "punchcard", width: WIDTH * sharp, height: HEIGHT * sharp });
  Object.assign(canvas.style, { width: `${WIDTH}px`, height: `${HEIGHT}px` });
  pen.scale(sharp, sharp);
  const useFont = size => Object.assign(pen, { font: `${size}px ui-monospace, Menlo, monospace`, textBaseline: "middle" });
  useFont(FONT);
  const layout = layoutOf(notes, name => pen.measureText(name).width);
  useFont(layout.font);
  return { ...layout, boxes: [], pen, canvas };
}
const widthOf = length => Math.max(length * BAR - 1, 2);

// Keeps the notes of a bar. The engine sends each one more than once, and the last one counts. Forgets those that can't be seen any more.
export function addBar(card, { bar, notes }) {
  card.boxes = [...card.boxes.filter(({ at, length }) => Math.floor(at) !== bar && at + length > bar - 3), ...notes];
}

// `now` is where the song is, in bars, and `playing` has the notes that sound.
export function drawCard({ boxes, rows, row, inside, pen }, now, playing) {
  const sounding = new Set(playing.map(({ track, note }) => `${track} ${note}`));
  const topOf = new Map(rows.map(({ note }, i) => [note, i * row])), nameOf = new Map(rows.map(({ note, name }) => [note, name]));
  pen.clearRect(0, 0, WIDTH, HEIGHT);
  pen.fillStyle = GRAY;
  if (!inside) rows.forEach(({ note, name }) => pen.fillText(name, NAMES - GAP - pen.measureText(name).width, topOf.get(note) + row / 2));
  pen.save();
  pen.beginPath(); pen.rect(NAMES, 0, WIDTH - NAMES, HEIGHT); pen.clip();
  boxes.forEach(({ track, at, length, note, plays }) => {
    const lit = plays && now >= at && now < at + length && sounding.has(`${track} ${note}`);
    pen.globalAlpha = plays ? 1 : 0.2;
    drawBox(pen, LINE + (at - now) * BAR, topOf.get(note) + 1, widthOf(length), Math.max(row - 2, 1), lit, inside ? nameOf.get(note) : "");
  });
  pen.restore();
  pen.fillStyle = GRAY;
  pen.fillRect(LINE, 0, 1, HEIGHT);
}

// White with black letters, and the opposite while it sounds.
function drawBox(pen, left, top, width, height, lit, name) {
  pen.fillStyle = "white"; pen.fillRect(left, top, width, height);
  if (lit) { pen.fillStyle = "black"; pen.fillRect(left + 1, top + 1, width - 2, height - 2); }
  pen.fillStyle = lit ? "white" : "black";
  pen.fillText(name, left + 2, top + height / 2);
}
