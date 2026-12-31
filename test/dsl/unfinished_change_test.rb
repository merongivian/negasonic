# frozen_string_literal: true

require "test_helper"

# Patterns that follow each other around lines, cycles and synths: every(cycle: 4).sometimes { play :c4 } is
# every(cycle: 4) { sometimes { play :c4 } }. For those in the block of a play, see PlayBlockTest.
class UnfinishedChangeTest < Minitest::Test
  include SongHelpers

  NESTED = {
    "every(cycle: 4).sometimes(chance: 0.6) {" => "every(cycle: 4) { sometimes(chance: 0.6) {",
    "sometimes.peek(of: 2) {" => "sometimes { peek(of: 2) {",
    "every(cycle: 2).steps(of: 3) {" => "every(cycle: 2) { steps(of: 3) {",
    "every(cycle: 2)\n.sometimes(chance: 0.8)\n.peek(of: 2) {" =>
      "every(cycle: 2) { sometimes(chance: 0.8) { peek(of: 2) {"
  }.freeze

  def test_it_is_like_one_inside_the_other
    NESTED.each do |dotted, nested|
      songs = [dotted, nested].map do |start|
        "freeze(cycles: 16) {\nplay 72\n#{start}\nplay 60, 64\nplay 67\n#{'}' * start.count('{')}\n}"
      end

      assert_equal(*songs.map { |song| notes(song, cycles: 16) }, dotted)
    end
  end

  def test_around_cycles_and_synths
    inside = "with_synth(:fm) { play 60, 64 }\ncycle(expand: 2) { play 67 }"
    songs = ["every(cycle: 2).sometimes(chance: 1) {\n#{inside}\n}",
             "every(cycle: 2) { sometimes(chance: 1) {\n#{inside}\n} }"]

    refute_empty notes(songs.first)
    assert_equal(*songs.map { |song| notes(song, cycles: 8) })
  end

  # The pieces of the code that light up with the first note.
  def lit(code)
    result = run!(code)
    note = engine.tick(result[:startsAt] - 0.4).find { |message| message[:do] == "note" }
    result[:places].values_at(*note[:written]).map { |(line, from), (_, to)| code.lines[line][from...to] }
  end

  def test_all_of_them_light_up
    assert_equal [".sometimes(chance: 1)", "60", "every(cycle: 2)", "play", "{", "}"],
                 lit("every(cycle: 2).sometimes(chance: 1) {\nplay 60\n}").sort
  end

  def test_without_a_block
    ["every(cycle: 4).sometimes", "every(cycle: 4)", "steps(of: 2)", "every(cycle: 4)\nplay 60",
     "cycle { every(cycle: 4) }", "play every(cycle: 4).peek(of: 2)"].each do |code|
      result = error_from("play 60\n#{code}")

      assert_equal "Give the notes in brackets or in a block", result[:error], code
      assert_equal 2, result[:line], code
    end
  end
end
