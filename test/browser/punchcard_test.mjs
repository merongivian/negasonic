// The rows of a card, and the bars that it keeps.
import test from "node:test"; import assert from "node:assert";
import { addBar, layoutOf, rowsOf } from "../../browser/punchcard.js";

test("a bar takes the place of the same one from before", () => {
  const card = { boxes: [] }, ats = () => card.boxes.map(({ at }) => at);
  addBar(card, { bar: 0, notes: [{ at: 0, length: 0.5 }] }); addBar(card, { bar: 1, notes: [{ at: 1, length: 0.5 }] });
  addBar(card, { bar: 1, notes: [{ at: 1.5, length: 0.5 }] });
  assert.deepEqual(ats(), [0, 1.5]);
});

test("notes that can't be seen any more are forgotten, but not the long ones", () => {
  const card = { boxes: [] };
  addBar(card, { bar: 0, notes: [{ at: 0, length: 0.5 }, { at: 0.5, length: 6 }] }); addBar(card, { bar: 5, notes: [{ at: 5, length: 0.5 }] });
  assert.deepEqual(card.boxes.map(({ at }) => at), [0.5, 5]);
});

test("one row for each note, with the highest first", () => {
  const notes = [{ note: 25, name: "kick" }, { note: 43, name: "hat" }, { note: 25, name: "kick" }];
  assert.deepEqual(rowsOf(notes).map(({ name }) => name), ["hat", "kick"]);
});

// Every letter is 8 pixels wide here. A bar has 270, and the picture is 80 high.
const layout = (names, length) => layoutOf(names.map((name, note) => ({ note, name, length })), name => name.length * 8);

test("the rows share the height, and the text shrinks with them", () => {
  assert.deepEqual([layout(["c4", "e4"], 0.5), layout(["c4", "e4", "g4", "a4", "b4", "c5", "d5", "e5"], 0.5)].map(({ row, font }) => [row, font]), [[40, 14], [10, 8]]);
});

test("the names are on the boxes if they fit, a little smaller if needed", () => {
  assert.deepEqual([layout(["c4"], 0.5), layout(["c4"], 0.0625)].map(({ inside, font }) => [inside, Math.round(font)]), [[true, 14], [true, 10]]);
});

test("if they would be too small, they are on the left, as big as they fit there", () => {
  assert.deepEqual([layout(["kick"], 0.0625), layout(["a_long_drum"], 0.0625)].map(({ inside, font }) => [inside, Math.round(font)]), [[false, 14], [false, 11]]);
});
