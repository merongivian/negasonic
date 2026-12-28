// Which words open and close the same block. `|` is the cursor.
import test from "node:test"; import assert from "node:assert";
import { pairAt } from "../../browser/blocks.js";

// The pair as [text, line], such as [["do", 0], ["end", 2]].
const pair = marked => {
  const code = marked.replace("|", "");
  return pairAt(code, marked.indexOf("|"))?.map(([from, to]) => [code.slice(from, to), code.slice(0, from).split("\n").length - 1]);
};
const cases = (about, list) => test(about, () => list.forEach(([code, expected]) => assert.deepEqual(pair(code), expected, code)));

const nested = "with_synth :fm do\n  cycle do\n    play :c4\n  end\nend", outer = [["do", 0], ["end", 4]], inner = [["do", 1], ["end", 3]];
cases("do and end, from either one", [
  [nested.replace("fm do", "fm |do"), outer], [nested.replace("fm do", "fm d|o"), outer], [nested.replace("fm do", "fm do|"), outer],
  [nested + "|", outer], [nested.replace("cycle do", "cycle do|"), inner], [nested.replace("  end", "  |end"), inner], [nested.replace("  end", "  end|"), inner],
]);

cases("other words that need an end", [
  ["if| true\n  play :c4\nend", [["if", 0], ["end", 2]]], ["def riff\n  play :c4\nend|", [["def", 0], ["end", 2]]],
  ["x = case| 1\nwhen 1 then 2\nend", [["case", 0], ["end", 2]]], ["while true do\n  play :c4\nend|", [["while", 0], ["end", 2]]],
  ["class A\nend|", [["class", 0], ["end", 1]]],
]);

cases("what lies between doesn't matter", [
  ["cycle do\n  play :c4 if true\n  4.times { play :e4 }\nend|", [["do", 0], ["end", 3]]],
  ["cycle do\n  # end\n  puts 'end'\n  def hit = 1\nend|", [["do", 0], ["end", 4]]],
  ["cycle {\n  4.times do\n  end|\n}", [["do", 1], ["end", 2]]],
]);

cases("nothing elsewhere", [
  ["with_synth| :fm do\nend", undefined], ["cycle do|\n  play :c4", undefined], ["play :c4\nend|", undefined], ["play :c4 if| true", undefined],
  ["cycle do\n  # end|\nend", undefined], ["", undefined],
]);
