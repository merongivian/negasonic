// The rows of a card, and the bars that it keeps.
import test from "node:test"; import assert from "node:assert";
import { addBar, rowsOf } from "../../browser/punchcard.js";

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
