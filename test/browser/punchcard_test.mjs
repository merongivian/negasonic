// Where the line of a card is, and when a cycle waits.
import test from "node:test"; import assert from "node:assert";
import { lineIn, rowsOf } from "../../browser/punchcard.js";

const at = (cycle, bar) => { const { at, waits } = lineIn({ bars: 1, every: 1, ...cycle }, bar); return [at, waits]; };

test("the line crosses a card once for all its bars", () => {
  assert.deepEqual([at({}, 0), at({}, 0.5), at({}, 3.25)], [[0, false], [0.5, false], [0.25, false]]);
  assert.deepEqual([at({ bars: 4 }, 1), at({ bars: 4 }, 6)], [[0.25, false], [0.5, false]]);
});

test("every: 2 waits one time and plays the next", () => {
  assert.deepEqual([0.5, 1.5, 2.5].map(bar => at({ every: 2 }, bar)[1]), [false, true, false]);
  assert.deepEqual([1, 3, 5].map(bar => at({ bars: 2, every: 2 }, bar)[1]), [false, true, false]);
});

test("one row for each note, with the highest first", () => {
  const notes = [{ note: 25, name: "kick" }, { note: 43, name: "hat" }, { note: 25, name: "kick" }];
  assert.deepEqual(rowsOf(notes).map(({ name }) => name), ["hat", "kick"]);
});
