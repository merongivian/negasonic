# frozen_string_literal: true

require_relative "test_helper"

# Finding the code behind each note, so that the editor can underline it while the note sounds.
class SongTextTest < Minitest::Test
  include SongHelpers

  def test_each_note_of_a_play = assert_equal([%w[play :c4], %w[play :e4]], written("play :c4, :e4"))

  def test_rests_have_no_note = assert_equal([%w[play :c4]], written("play :rest, :c4"))

  def test_the_loop_around_a_play
    assert_equal([["play", "note + 12", "[60, 62].each"]] * 2, written("[60, 62].each { |note| play note + 12 }"))
  end

  def test_the_cycle_and_the_instrument
    code = "with_instrument(:a,\n  synth: :drums) do\n  cycle(every: 2) { play :kick }\nend"
    assert_equal [["play", ":kick", "cycle(every: 2)", "with_instrument(:a,\n  synth: :drums)"]], written(code)
  end

  def test_the_synth_and_effects
    code = <<~SONG
      warm = synth(:fm)
      wide = fx do
        echo wet: 9
        reverb
      end
      with_instrument(:a, synth: warm, fx: wide) { play 60 }
    SONG
    instrument = "with_instrument(:a, synth: warm, fx: wide)"
    assert_equal ["play", "60", instrument, "synth(:fm)", "echo wet: 9", "fx", "reverb"], written(code).first
  end

  def test_a_method = assert_equal([["play", ":c4", "riff"]], written("def riff = play(:c4)\nriff"))

  def test_a_list_is_underlined_as_a_whole
    assert_equal([["play", "notes.reverse"]] * 2, written("notes = [60, 64]\nplay notes.reverse"))
    assert_equal([["play", "*notes"]] * 2, written("notes = [60, 64]\nplay(*notes)"))
  end

  def test_two_plays_on_one_line = assert_equal([%w[play :c4], %w[play :e4]], written("play(:c4); play(:e4)"))

  def test_nested_loops_on_one_line
    code = "[30].each { |a| [31].each { |b| play a + b } }; [60].each { |c| play c }"
    assert_equal [["play", "a + b", "[31].each", "[30].each"], ["play", "c", "[60].each"]], written(code)
  end

  def test_a_play_that_never_runs_leaves_its_line_out
    assert_equal([[], %w[play :g4]], written("play(:c4); play(:e4) if false\nplay :g4"))
  end

  def test_accents_and_emoji_before_a_note = assert_equal([%w[play :c4]], written("a = 'é😀'; play :c4"))

  private

  # The pieces of code behind each note that plays, in order.
  def written(code)
    result = run!(code)
    notes = engine.tick(result[:startsAt]).select { |message| message[:do] == "note" }
    notes.map { |note| note[:written].map { |number| text(code, result[:places][number]) } }
  end

  def text(code, range)
    first, last = range.map { |line, column| offset(code, line, column) }
    code.encode("UTF-16LE").byteslice(first...last).encode("UTF-8")
  end

  # The editor counts columns in UTF-16, like JavaScript.
  def offset(code, line, column) = code.lines.first(line).join.encode("UTF-16LE").bytesize + (column * 2)
end
