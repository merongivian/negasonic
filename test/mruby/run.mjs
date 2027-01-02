// Runs Ruby lines in the page's Ruby: node run.mjs FILE, with a JSON list of them. It prints a JSON list of what they give.
import fs from "fs";
import startRuby from "../../browser/ruby.mjs";

const vm = await startRuby();
if (vm.ccall("start", "number", [], [])) throw new Error("Ruby didn't start");

const lines = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
console.log(JSON.stringify(lines.map(line => vm.ccall("ask", "string", ["string"], [line]))));
