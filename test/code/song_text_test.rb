# frozen_string_literal: true

require "test_helper"

# Finding the code behind each note, so that the editor can underline it while the note sounds.
class SongTextTest < Minitest::Test
  include SongHelpers

  ENDS = ["do", "end", "{", "}", "(", ")", "[", "]", "%i[", "%w["].freeze

  def test_each_note_of_a_play = assert_equal([%w[play :c4], %w[play :e4]], written("play :c4, :e4"))

  def test_rests_and_holds
    assert_equal([%w[play :rest], %w[play :c4], %w[play :h]], written("play :rest, :c4, :h"))
    assert_equal([%w[play :c4], ["play", ":h", "alternate("]], written("play :c4, alternate(:h, :e4)"))
  end

  def test_the_loop_around_a_play = assert_equal([["play", "60", "2.times"]] * 2, written("2.times { play 60 }"))

  def test_the_note_of_a_list_in_a_loop
    assert_equal([["play", "note", ".each", "60"], ["play", "note", ".each", "62"]],
                 written("[60, 62].each { |note| play note }"))
  end

  def test_a_list_made_somewhere_else
    code = "notes = [60, 64]\nhigher = notes.map { |note| 12 + note - 5 }.reverse\nhigher.each { |note| play note }"
    assert_equal([["play", "note", "higher.each", "64"], ["play", "note", "higher.each", "60"]], written(code))
  end

  def test_adding_two_written_notes_keeps_both
    assert_equal([["play", "root + step", ".each", ".each", "60", "7"]],
                 written("[60].each { |root| [7].each { |step| play root + step } }"))
  end

  def test_a_list_over_several_lines
    assert_equal([%w[play .reverse 64], %w[play .reverse 60]], written("play [\n     60,\n     64\n].reverse"))
    assert_equal([%w[play notes c4], %w[play notes e4]], written("notes = %i[\n  c4\n  e4\n]\nplay notes"))
  end

  def test_a_list_inside_a_list
    assert_equal([%w[play 60], %w[play 64], %w[play 67]], written("play [60, [64, 67]]"))
  end

  def test_only_the_note_whose_turn_it_is
    assert_equal([["play", "60", "alternate("], %w[play 67]], written("play alternate(60, 64), 67"))
    assert_equal([["play", "60"], ["play", "64", "alternate("]], written("play [60, alternate(64, 67)]"))
    assert_equal([["play", "60"], ["play", "64", "alt("]], written("play 60, alt(64, 67)"))
  end

  def test_steps
    assert_equal([["play", "60", "steps("], ["play", "64", "steps("], ["play", "60", "steps("]],
                 written("play steps(60, 64, of: 3)"))
    assert_equal(%w[60 64 60 64], written("play steps(60, 64)").map { |places| places[1] })
  end

  def test_a_note_that_may_play
    assert_equal([["play", "60", "choose("]], written("play choose(60, 60)"))
    assert_equal([["play", "60", "stack("], ["play", "64", "stack("]], written("play stack(60, 64)"))
    assert_equal([["play", "60", "maybe("]], written("play maybe(60, chance: 1)"))
    assert_equal([["play", "60", "maybe("], ["play", "64", "maybe("]], written("play maybe(60, 64, chance: 1)"))
    assert_equal([["play", "60", "every("]], written("play every(60, cycle: 2)"))
    assert_equal([["play", "60", "peek("]], written("play peek(60, at: [1, 2], of: 2)"))
    assert_equal([["play", "maybe(note, chance: 1)"]], written("note = 60\nplay maybe(note, chance: 1)"))
  end

  def test_lists_of_names
    assert_equal([%w[play notes c4], %w[play notes e4]], written("notes = %i[c4 e4]\nplay notes"))
    assert_equal([["play", "notes", ":c4"], ["play", "notes", "'e4'"]], written("notes = [:c4, 'e4']\nplay notes"))
  end

  def test_a_chord_and_the_list_it_was_made_from
    code = "[[:a3, :minor]].each { |note, name| play chord(note, name).first }"
    assert_equal [["play", "chord(note, name).first", ".each", "chord(note, name)", ":a3", ":minor"]], written(code)
  end

  def test_a_scale
    assert_equal ["play", "run", "scale(:c, :major)"], written("run = scale(:c, :major)\nplay run").first
  end

  def test_a_list_of_chords
    code = "[chord(:c4, :major), chord(:a3, :minor)].each { |notes| play notes[0] }"
    around = ["play", "notes[0]", ".each"]
    assert_equal [[*around, "chord(:c4, :major)"], [*around, "chord(:a3, :minor)"]], written(code)
  end

  def test_a_list_without_values_of_its_own
    assert_equal([["play", "[root, root + 12]"]] * 2, written("root = 60\nplay [root, root + 12]"))
  end

  def test_chord_degree
    assert_equal ["play", "chord_degree(step, :c4, :major)", ".each", "I"],
                 written("%w[I].each { |step| play chord_degree(step, :c4, :major) }").first
  end

  # Ruby checks some values too closely for the ones that know their place. Then the song plays without them.
  def test_a_song_that_needs_the_real_values_still_plays
    assert_equal [["play", "Math.sqrt(squares.first).round"]],
                 written("squares = [3600]\nplay Math.sqrt(squares.first).round")
  end

  def test_the_cycle_and_the_synth
    code = "synth(:drums,\n  volume: 90) do\n  every(cycle: 2) { cycle { play :kick } }\nend"
    assert_equal [["play", ":kick", "every(cycle: 2)"]], written(code)
    assert_equal ["cycle {", "}"], starts(code)
  end

  def test_the_effects_around_a_note
    code = "fx :reverb, wet: 9 do\n  fx(:echo) { play 60 }\n  fx(:eq) { play 62 }\nend"
    assert_equal [%w[play 60], %w[play 62]], written(code)
  end

  def test_a_method = assert_equal([["play", ":c4", "riff"]], written("def riff = play(:c4)\nriff"))

  def test_a_list_in_a_play
    code = "notes = [60, 64]\nplay notes.reverse"
    assert_equal([%w[play notes.reverse 64], %w[play notes.reverse 60]], written(code))
    assert_equal([%w[play *notes 60], %w[play *notes 64]], written("notes = [60, 64]\nplay(*notes)"))
    assert_equal([%w[play 60], %w[play 64]], written("play [60, 64]"))
  end

  def test_two_plays_on_one_line = assert_equal([%w[play :c4], %w[play :e4]], written("play(:c4); play(:e4)"))

  def test_nested_loops_on_one_line
    code = "1.times { |a| 2.times { |b| play 60 + a + b } }; 3.times { |c| play 60 + c }"
    assert_equal [["play", "60 + a + b", "2.times", "1.times"], ["play", "60 + c", "3.times"]], written(code).uniq
  end

  def test_a_play_that_never_runs_leaves_its_line_out
    assert_equal([[], %w[play :g4]], written("play(:c4); play(:e4) if false\nplay :g4"))
  end

  def test_accents_and_emoji_before_a_note = assert_equal([%w[play :c4]], written("a = 'é😀'; play :c4"))

  def test_the_ends_of_the_blocks_around_a_note
    code = "fx :eq do\n  2.times do |n|\n    [60].each { |note| play note }\n  end\nend"
    assert_equal([["[ 2", "] 2", "do 1", "end 3", "{ 2", "} 2"]] * 2, ends(code).map(&:sort))
  end

  def test_the_brackets_of_a_play
    assert_equal([["( 0", ") 2"]], ends("play(\n  :c4\n)"))
    assert_equal([[]], ends("play :c4"))
    assert_equal([[], []], ends("play (:c4), :rest"))
  end

  def test_the_brackets_of_a_list
    assert_equal([["[ 0", "] 3"]] * 2, ends("notes = [\n  :c4,\n  :e4\n]\nplay notes"))
    assert_equal([["%i[ 0", "] 1"]], ends("notes = %i[c4\n]\nplay notes"))
    assert_equal([["[ 0", "] 0"], ["[ 0", "] 0", "[ 0", "] 0"]], ends("play [60, [64]]"))
  end

  def test_only_the_blocks_around_a_note = assert_equal([["{ 1", "} 1"]], ends("2.times { }\n1.times { play 60 }"))

  def test_the_block_of_a_pattern
    assert_equal([%w[play 60 alternate]], written("alternate do\n  play 60\n  play 64\nend"))
    assert_equal([["do 0", "end 3"]], ends("alternate do\n  play 60\n  play 64\nend"))
    assert_equal([%w[play 60 alt], %w[play 64 stack]], written("alt { play 60 }; stack { play 64 }"))
    assert_equal([%w[play 60 choose alternate]], written("alternate { choose { play 60 } }"))
  end

  def test_the_ends_of_blocks_after_an_emoji = assert_equal([["{ 0", "} 0"]], ends("a = '😀'; 1.times { play 60 }"))

  def test_a_long_cycle_on_several_lines
    assert_equal ["cycle(\n  sustain: 1\n) do", "end"],
                 starts("every(cycle: 2) {\ncycle(\n  sustain: 1\n) do\n  play :c4\nend\n}")
  end

  def test_only_the_cycle_that_is_long
    assert_equal ["cycle(:sustain) {", "}"],
                 starts("cycle { play 60 }; every(cycle: 2) { cycle(:sustain) { play 60 } }")
    assert_equal ["cycle {", "}"], starts("every(cycle: 2) { cycle { fx(:eq) { play 60 } } }")
  end

  def test_a_block_from_somewhere_else
    assert_equal ["cycle(&riff)"], starts("riff = -> { play 60 }\nevery(cycle: 2) { cycle(&riff) }")
  end

  private

  # The code of the long cycles that start with the first bar.
  def starts(code)
    @engine = nil
    result = run!(code)
    start = engine.tick(result[:startsAt]).find { |message| message[:do] == "start" }
    start[:written].map { |number| text(code, result[:places][number]) }
  end

  # The pieces of code behind each note, rest and hold, in order, without what opens and closes it.
  def written(code) = pieces(code).map { |places| places.map(&:first) - ENDS }

  # What opens and closes the code around each note, with its line.
  def ends(code)
    pieces(code).map { |places| places.filter_map { |text, line| "#{text} #{line}" if ENDS.include?(text) } }
  end

  # The text and the line of each piece.
  def pieces(code)
    @engine = nil
    result = run!(code)
    notes = engine.tick(result[:startsAt]).select { |message| %w[note rest].include?(message[:do]) }
    notes.map { |note| note[:written].map { |number| piece(code, result[:places][number]) } }
  end

  def piece(code, range) = [text(code, range), range.first.first]

  def text(code, range)
    first, last = range.map { |line, column| offset(code, line, column) }
    code.encode("UTF-16LE").byteslice(first...last).encode("UTF-8")
  end

  # The editor counts columns in UTF-16, like JavaScript.
  def offset(code, line, column) = code.lines.first(line).join.encode("UTF-16LE").bytesize + (column * 2)
end
