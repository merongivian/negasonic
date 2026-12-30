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

// Every letter is 8 pixels wide here. A bar has 270, and the picture is normally 80 high.
const layout = (names, length) => layoutOf(names.map((name, note) => ({ note, name, length })), name => name.length * 8);
const EIGHT = ["c4", "e4", "g4", "b4", "c5", "e5", "g5", "c6"];

test("the rows share the height, and it grows when the names need more", () => {
  assert.deepEqual([["c4", "e4"], EIGHT.slice(0, 5), EIGHT].map(names => layout(names, 0.5)).map(({ row, height }) => [row, height]), [[40, 80], [16, 80], [16, 128]]);
});

test("the names are on the boxes only if all of them fit", () => {
  assert.deepEqual([layout(["c4"], 0.5), layout(EIGHT, 0.125), layout(["c4"], 0.0625), layout(["c4", "snare"], 0.125)].map(({ inside }) => inside), [true, true, false, false]);
});

test("on the left they have the room that the longest one needs", () => {
  assert.deepEqual([layout(["c4"], 0.0625), layout(["open_hat"], 0.0625), layout(["open_hat"], 0.5)].map(({ names }) => names), [48, 69, 48]);
});
