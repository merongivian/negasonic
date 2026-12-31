// Draws the punchcard of a cycle or a synth, with a row for each of its notes. As in Strudel, the line stays in the middle and the
// notes move past it: those that already played are on its left.
const BARS = 2; // how many it shows
// All the pictures have the same width and the line in the same place, so that they can be compared. The text never shrinks: with many
// notes, the picture gets higher than HEIGHT, because a row has at least ROW. NAMES is the room on the left, or more for a long name,
// and GAP is what stays free between the longest name and the boxes.
const WIDTH = 540, HEIGHT = 80, ROW = 16, BAR = WIDTH / BARS, LINE = WIDTH / 2, NAMES = 48, GAP = 5; // in pixels
const FONT = 14, GRAY = "#7d8492", DARK = "#45464a", LIGHT = "#b9bec9"; // the code's font has 16 pixels

// Its notes, each one once, from the highest to the lowest.
export const rowsOf = notes => [...new Map(notes.map(({ note, name }) => [note, { note, name }])).values()].sort((a, b) => b.note - a.note);

// How high the rows are, and where the names go: on the boxes if they all fit there, and if not, on the left.
// `textWidth` tells how wide a name is.
export function layoutOf(notes, textWidth) {
  const rows = rowsOf(notes), row = Math.max(HEIGHT / rows.length, ROW);
  const inside = notes.every(({ name, length }) => textWidth(name) <= widthOf(length) - 4);
  const longest = Math.max(...rows.map(({ name }) => textWidth(name)));
  return { rows, row, height: row * rows.length, inside, names: inside ? NAMES : Math.max(NAMES, longest + GAP) };
}

export function makeCard(notes) {
  const canvas = document.createElement("canvas");
  return fit({ notes, boxes: [], canvas, pen: canvas.getContext("2d") });
}

// Gives the picture the size that its notes need.
function fit(card) {
  const { notes, canvas, pen } = card, sharp = window.devicePixelRatio || 1;
  const useFont = () => Object.assign(pen, { font: `${FONT}px ui-monospace, Menlo, monospace`, textBaseline: "middle" });
  useFont();
  const layout = layoutOf(notes, name => pen.measureText(name).width);
  Object.assign(canvas, { className: "punchcard", width: WIDTH * sharp, height: layout.height * sharp });
  Object.assign(canvas.style, { width: `${WIDTH}px`, height: `${layout.height}px` });
  pen.scale(sharp, sharp);
  useFont(); // a canvas forgets it when its size changes
  return Object.assign(card, layout);
}
const widthOf = length => Math.max(length * BAR - 1, 2);

// The engine doesn't know every note that a block can make. Says whether these ones needed more rows.
export function addRows(card, notes) {
  const more = notes.filter(({ note }) => !card.rows.some(row => row.note === note));
  if (more.length) fit(Object.assign(card, { notes: [...card.notes, ...more] }));
  return more.length > 0;
}

// Keeps the notes of a bar. The engine sends each one more than once, and the last one counts. Forgets those that can't be seen any more.
export function addBar(card, { bar, notes }) {
  card.boxes = [...card.boxes.filter(({ at, length }) => Math.floor(at) !== bar && at + length > bar - 3), ...notes];
}

// `now` is where the song is, in bars, and `playing` has the notes that sound.
export function drawCard({ boxes, rows, row, height, inside, names, pen }, now, playing) {
  const sounding = new Set(playing.map(({ track, note }) => `${track} ${note}`));
  const topOf = new Map(rows.map(({ note }, i) => [note, i * row])), nameOf = new Map(rows.map(({ note, name }) => [note, name]));
  pen.clearRect(0, 0, WIDTH, height);
  pen.fillStyle = GRAY;
  if (!inside) rows.forEach(({ note, name }) => pen.fillText(name, 0, topOf.get(note) + row / 2));
  pen.save();
  pen.beginPath(); pen.rect(names, 0, WIDTH - names, height); pen.clip();
  boxes.forEach(({ track, at, length, note, plays }) => {
    const lit = plays && now >= at && now < at + length && sounding.has(`${track} ${note}`);
    drawBox(pen, LINE + (at - now) * BAR, topOf.get(note) + 1, widthOf(length), row - 2, plays, lit, inside ? nameOf.get(note) : "");
  });
  pen.restore();
  pen.fillStyle = GRAY;
  pen.fillRect(LINE, 0, 1, height);
}

// White with black letters, and the opposite while it sounds. The ones that don't play are dark, with letters that can still be read.
function drawBox(pen, left, top, width, height, plays, lit, name) {
  pen.fillStyle = plays ? "white" : DARK; pen.fillRect(left, top, width, height);
  if (lit) { pen.fillStyle = "black"; pen.fillRect(left + 1, top + 1, width - 2, height - 2); }
  pen.fillStyle = !plays ? LIGHT : lit ? "white" : "black";
  pen.fillText(name, left + 2, top + height / 2);
}
