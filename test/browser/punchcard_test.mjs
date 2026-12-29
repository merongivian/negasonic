// Which turns of a cycle a card shows, and its rows.
import test from "node:test"; import assert from "node:assert";
import { isSkipped, rowsOf, turnsIn } from "../../browser/punchcard.js";

const turns = (cycle, from, to) => turnsIn({ bars: 1, every: 1, turns: [[]], ...cycle }, from, to).map(({ at, waits }) => [at, waits]);

test("every turn that can be seen, even a part of it", () => {
  assert.deepEqual(turns({}, 1.5, 3.5), [[1, false], [2, false], [3, false]]);
  assert.deepEqual(turns({ bars: 4 }, 3, 5), [[0, false], [4, false]]);
  assert.deepEqual(turns({ bars: 4 }, 5, 7), [[4, false]]);
});

test("nothing before the song starts", () => {
  assert.deepEqual(turns({}, -1, 1), [[0, false]]);
});

test("every: 2 plays one turn and waits for the next", () => {
  assert.deepEqual(turns({ every: 2 }, 0, 4), [[0, false], [1, true], [2, false], [3, true]]);
  assert.deepEqual(turns({ bars: 2, every: 2 }, 0, 6), [[0, false], [2, true], [4, false]]);
});

test("each time it plays, the next of its turns", () => {
  const cycle = { bars: 1, every: 2, turns: ["a", "b"] };
  assert.deepEqual(turnsIn(cycle, 0, 6).map(({ notes }) => notes), ["a", "a", "b", "b", "a", "a"]);
});

test("a skipped note is one with its track, number and place", () => {
  const skipped = [{ track: 1, note: 60, at: 2.5 }], is = note => isSkipped({ track: 1, note: 60, at: 2.5000001, ...note }, skipped);
  assert.deepEqual([is({}), is({ track: 2 }), is({ note: 61 }), is({ at: 3.5 })], [true, false, false, false]);
});

test("one row for each note, with the highest first", () => {
  const notes = [{ note: 25, name: "kick" }, { note: 43, name: "hat" }, { note: 25, name: "kick" }];
  assert.deepEqual(rowsOf(notes).map(({ name }) => name), ["hat", "kick"]);
});
