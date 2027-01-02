# frozen_string_literal: true

require "test_helper"

# After a phrase, a change with :each is for each of its plays on its own: play(riff).reverse(:each)
class EachPlayOfAPhraseTest < Minitest::Test
  include SongHelpers

  PLAYS = ["play(:c4, :d4, :e4, :f4)", "play(:g4, :b4)", "play(:d5, :a4, :r, :c5)"].freeze
  CHANGES = { "plus(12)" => "plus(12, :each)", "minus(5)" => "minus(5, each: true)", "repeat(2)" => "repeat(2, :each)",
              "up(1, scale: [:c, :major])" => "up(1, :each, scale: [:c, :major])",
              "down(1, scale: [:c, :major])" => "down(1, :each, scale: [:c, :major])", "reverse" => "reverse(:each)",
              "shuffle(seed: 3)" => "shuffle(:each, seed: 3)", "rotate" => "rotate(:each)",
              "rotate(2)" => "rotate(2, :each)", "late(0.3)" => "late(0.3, :each)", "synth(:fm)" => "synth(:fm, :each)",
              "fx(:reverb)" => "fx(:reverb, :each)" }.freeze
  CONDITIONS = ["", "every(cycle: 2).", "peek(at: 2, of: 2).", "every(notes: 3).", "steps(of: 3).",
                "every(cycle: 2).peek(of: 2)."].freeze

  def phrase(*lines) = "riff = phrase {\n#{lines.join("\n")}\n}\n"

  def assert_same(wanted, code, cycles: 6)
    assert_equal notes(wanted, cycles: cycles).sort, notes(code, cycles: cycles).sort, code
  end

  def test_as_after_each_of_its_plays
    CONDITIONS.product(CHANGES.to_a).each do |condition, (change, each)|
      wanted = PLAYS.map { |play| "#{play}.#{condition}#{change}" }.join("\n")

      assert_same wanted, "#{phrase(*PLAYS)}play(riff).#{condition}#{each}"
      assert_same wanted, "#{phrase(*PLAYS)}play riff do\n#{condition}#{each}\nend"
      assert_same wanted, "#{phrase(*PLAYS)}play(riff) { it.#{condition}#{each} }"
    end
  end

  def test_with_other_changes
    assert_same "play(:b4, :g4)\nplay(:f4, :e4, :d4, :c4)",
                "#{phrase(*PLAYS.first(2))}play(riff).reverse.reverse(:each)"
    assert_same "play(:e5, :c5)\nplay(:g4, :b4).reverse",
                "#{phrase('play(:c4, :e4).plus(12)', 'play :g4, :b4')}play riff do\nreverse :each\nend"
  end

  def test_it_can_be_off
    ["play(riff).reverse", "play(riff) { it.reverse }"].each do |code|
      assert_same "#{phrase(*PLAYS)}#{code}", "#{phrase(*PLAYS)}#{code.sub('reverse', 'reverse(each: false)')}"
    end
  end

  def test_other_lists_have_no_plays
    assert_equal "reverse goes after a play, and the play needs parentheses: play(:c4, :e4).reverse",
                 error_from("play [:c4, :e4].reverse(:each)")[:error]
  end

  def test_plays_in_its_patterns
    assert_same "alternate { play :e4, :c4\nplay :b4, :g4 }\nplay :a4",
                "#{phrase("alternate { play :c4, :e4\nplay :g4, :b4 }", 'play :a4')}play(riff).reverse(:each)"
    assert_same "stack { play :e4, :c4\nplay :b4, :g4, :d4 }\nplay :a4",
                "#{phrase("stack { play :c4, :e4\nplay :d4, :g4, :b4 }", 'play :a4')}play(riff).reverse(:each)"
  end

  def test_after_a_stack
    assert_same "stack { play :e4, :c4\nplay :e5, :c5 }\nstack { play :b4, :g4\nplay :b5, :g5 }",
                "#{phrase('play :c4, :e4', 'play :g4, :b4')}play(riff).stack { it + 12 }.reverse(:each)"
  end

  def test_sometimes_is_for_all_of_them
    played = notes("#{phrase('play 60, 62', 'play 64, 65')}play(riff).sometimes.reverse(:each)", cycles: 40)

    assert_equal [[37, 39, 41, 42], [39, 37, 42, 41]], played.map(&:last).each_slice(4).uniq.sort
  end

  # The notes of each play, for several loads of the song.
  def loads(code) = Array.new(20) { notes(code).map(&:last).each_slice(5).to_a.tap { @engine = nil } }

  def test_each_play_has_an_order_of_its_own
    plays = loads("#{phrase('play 60, 61, 62, 63, 64', 'play 70, 71, 72, 73, 74')}play(riff).shuffle(:each)")

    assert_equal [[[*37..41], [*47..51]]], plays.map { |both| both.map(&:sort) }.uniq
    assert_operator plays.count { |low, high| low != high.map { |note| note - 10 } }, :>, 15
  end

  def test_a_play_without_a_phrase
    ["play(:c4, :e4).reverse(:each)", "play(:c4, [:e4, :g4]).every(cycle: 2).plus(12, :each)",
     "play(:c4) { shuffle :each }", "play(:c4, :e4) { it.reverse(:each) }"].each do |code|
      assert_equal "each is for several plays, such as reverse(:each) { play :c4, :e4 }, or " \
                   "play(riff).reverse(:each) for those of a phrase. Here there is only one",
                   error_from(code)[:error], code
    end
  end
end
