---
name: ruby-testing-conventions
description: Use when creating or modifying any file under test/ in this project, before writing the test
---

# Testing conventions

Tests use Minitest. JavaScript audio code is tested with Node's own runner, started from `test/browser/browser_test.rb`.

## Core principles

1. **See it fail first,** and for the reason you expect. A test that fails because of a typo proves nothing.
2. **Test what a song does,** not how: use the `SongHelpers` in `test_helper.rb` and check which notes play and when.
3. **One behavior per test,** and the name says it: `test_a_mistake_keeps_the_old_song`.
4. **Use the real thing.** Real SunVox, real files. No mocks.
5. **Exact values.** Compare whole results (`[[0, 37], [0.5, 41]]`), not "something came back".
6. **No sleeping.** The engine takes the time as an argument, so pass the time you need.

## Layout

| Where | What |
|-------|------|
| `test/` | The engine and the examples |
| `test/dsl/` | The language, one file per class or topic |
| `test/code/` | Reading the text of a song |
| `test/sunvox/` | The synths and effects that SunVox has |
| `test/studio/` | The synths and effects that a song has loaded |
| `test/editor/` | What the page shows around the code |
| `test/browser/` | The page, the audio code and the catalog |
| `test/claude/` | The hooks in `.claude/` |

Every bug fix starts with a test that reproduces the bug.
