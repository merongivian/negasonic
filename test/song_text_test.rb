# frozen_string_literal: true

require_relative "test_helper"

# Finding where each note is written, so that the editor can underline it while it sounds.
class SongTextTest < Minitest::Test
  include SongHelpers

  def test_each_note_of_a_play = assert_equal([":c4", ":e4"], written("play :c4, :e4"))

  def test_rests_have_no_note = assert_equal([":c4"], written("play :rest, :c4"))

  def test_the_same_play_in_a_loop = assert_equal(["note + 12"] * 2, written("[60, 62].each { |note| play note + 12 }"))

  def test_inside_instruments_and_cycles
    assert_equal([":kick", ":e4"], written("with_instrument(:a, synth: :drums) { play :kick }\ncycle { play :e4 }"))
  end

  def test_a_list_is_underlined_as_a_whole
    assert_equal(["notes.reverse"] * 2, written("notes = [60, 64]\nplay notes.reverse"))
    assert_equal(["*notes"] * 2, written("notes = [60, 64]\nplay(*notes)"))
  end

  def test_two_plays_on_one_line = assert_equal([":c4", ":e4"], written("play(:c4); play(:e4)"))

  def test_a_play_that_never_runs_leaves_its_line_out
    assert_equal([nil, ":g4"], written("play(:c4); play(:e4) if false\nplay :g4"))
  end

  def test_accents_and_emoji_before_a_note = assert_equal([":c4"], written("a = 'é😀'; play :c4"))

  def test_the_result_lists_every_place_once
    places = run!("2.times { play :c4 }\nplay :e4, :rest")[:places]
    assert_equal [[[0, 15], [0, 18]], [[1, 5], [1, 8]], [[1, 10], [1, 15]]], places
  end

  private

  # The text of each note that plays, in order.
  def written(code)
    start = run!(code)[:startsAt]
    engine.tick(start).select { |message| message[:do] == "note" }.map { |message| text(code, message[:written]) }
  end

  # The editor counts columns in UTF-16, like JavaScript.
  def text(code, range)
    return unless range

    (line, from), (_, to) = range
    code.lines[line].encode("UTF-16LE").byteslice(from * 2, (to - from) * 2).encode("UTF-8")
  end
end
