// Plays the example songs with the Ruby of the page, before GitHub publishes it: node mruby/check.mjs
import fs from "fs";
import startRuby from "../browser/ruby.mjs";

const vm = await startRuby();
if (vm.ccall("start", "number", [], [])) throw new Error("Ruby didn't start");

const ruby = code => JSON.parse(vm.ccall("ask", "string", ["string"], [`JSON.generate(${code})`]));
const songs = ["browser/example.rb", ...fs.readdirSync("examples").map(file => `examples/${file}`)];
for (const song of songs) {
  const code = JSON.stringify(fs.readFileSync(song, "utf8")).replace(/#/g, "\\#");
  const { ok, error, messages, startsAt } = ruby(`ENGINE.run(${code}) { 0.0 }`);
  const notes = ok ? [...messages, ...ruby(`ENGINE.tick(${startsAt})`)].filter(one => one.do === "note").length : 0;
  if (!notes) throw new Error(`${song}: ${error ?? "no notes"}`);
  console.log(song, notes, "notes");
}
