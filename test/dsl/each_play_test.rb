# frozen_string_literal: true

require "test_helper"

# With :each, a change around plays is for each of them on its own: reverse(:each) { play :c4, :e4; play :g4, :b4 }
class EachPlayTest < Minitest::Test
  include SongHelpers

  PLAYS = ["play :c4, :d4, :e4, :f4", "play :g4, :a4, :b4, :c5", "play :d5, :r"].freeze
  CHANGES = ["plus(12)", "minus(5)", "up(1, scale: [:c, :major])", "down(1, scale: [:c, :major])", "repeat(2)",
             "synth(:fm)", "fx(:reverb)", "reverse"].freeze
  CONDITIONS = ["", "every(cycle: 2).", "peek(at: 2, of: 2).", "steps(of: 3).", "every(notes: 3).",
                "every(cycle: 2).peek(of: 2)."].freeze

  # An option goes last in Ruby.
  def each(change) = change == "reverse" ? "reverse(:each)" : change.sub(/(, scale.*)?\)$/, ', :each\1)')

  def assert_same(wanted, code, cycles: 6)
    assert_equal notes(wanted, cycles: cycles).sort, notes(code, cycles: cycles).sort, code
  end

  def test_as_a_block_around_each_play
    CONDITIONS.product(CHANGES).each do |condition, change|
      next if condition.empty? && change.match?(/synth|fx/)

      wanted = PLAYS.map { |play| "#{condition}#{change} {\n#{play} }" }.join("\n")

      assert_same wanted, "#{condition}#{each(change)} do\n#{PLAYS.join("\n")}\nend"
    end
  end

  def test_backwards
    assert_same "play :e4, :c4\nplay :b4, :g4", "reverse(:each) { play :c4, :e4\nplay :g4, :b4 }"
    assert_same "play [:g4, :e4], :c4\nplay :a4", "reverse(each: true) { play :c4, [:e4, :g4]\nplay :a4 }"
  end

  def test_normally_it_is_off
    assert_same "reverse {\n#{PLAYS.join("\n")} }", "reverse(each: false) {\n#{PLAYS.join("\n")} }"
  end

  def test_plays_do_their_own_changes_first
    assert_same "play(:g4, :c4, :e4).reverse\nplay(60, 62).plus(1).reverse",
                "reverse(:each) { play(:c4, :e4, :g4).rotate(2)\nplay(60, 62) { plus 1 } }"
  end

  def test_in_cycles_patterns_and_phrases
    assert_same "cycle { play :e4, :c4\nplay :b4, :g4 }", "reverse(:each) { cycle { play :c4, :e4\nplay :g4, :b4 } }"
    assert_same "alternate { play :e4, :c4\nplay :b4, :g4 }",
                "reverse(:each) { alternate { play :c4, :e4\nplay :g4, :b4 } }"
    riff = "riff = phrase { play :c4, :e4\nplay :g4 }\n"

    assert_same "play :g4\nplay :e4, :c4\nplay :b4, :a4", "#{riff}reverse(:each) { play riff\nplay :a4, :b4 }"
  end

  def test_inside_others
    assert_same "play :b4, :g4\nplay :e4, :c4", "reverse { plus(0, :each) { play :c4, :e4\nplay :g4, :b4 } }"
    assert_same "play :g4, :b4\nplay :c4, :e4", "reverse { reverse(:each) { play :c4, :e4\nplay :g4, :b4 } }"
  end

  def test_a_play_with_a_name_can_change_after_the_block
    ["reverse", "reverse(:each)", "peek(of: 1).plus(0, :each)"].each do |around|
      assert_same "cycle { play 61 }", "one = nil\n#{around} { cycle { one = play(60) } }\none.plus(1)"
    end
  end

  def test_sometimes_is_for_all_of_them
    played = notes("sometimes.reverse(:each) { play 60, 62\nplay 64, 65 }", cycles: 40).map(&:last).each_slice(4)

    assert_equal [[37, 39, 41, 42], [39, 37, 42, 41]], played.uniq.sort
  end

  def test_it_can_freeze
    plays = "play 60, 62\nplay 64, 65"
    song = "freeze(seed: 2, cycles: 4) { sometimes.peek(of: 2).plus(1, :each) { #{plays} } }"
    first, again = notes(song, cycles: 16).map(&:last).each_slice(16).first(2)

    assert_equal first, again
  end

  def added(code)
    @engine = nil
    (run!(code)[:messages] + engine.tick(2.0)).select { |message| message[:do] == "add" }
  end

  def test_a_play_keeps_its_attack
    assert_equal added("play(:c4, attack: 200).peek(of: 1).synth(:fm)"),
                 added("peek(of: 1).synth(:fm, :each) { play :c4, attack: 200 }")
  end

  # There it changes nothing, as in plus(12, :each), because all the notes have the synth or the effect.
  def test_synth_and_fx_without_a_condition
    { "synth(:fm)" => ["synth(:fm, :each)", "synth(:fm, each: true)", "synth(:fm, each: false)"],
      "synth(:fm, :punchcard, volume: 50)" => ["synth(:fm, :punchcard, :each, volume: 50)"],
      "fx(:reverb, wet: 50)" => ["fx(:reverb, :each, wet: 50)", "fx(:reverb, wet: 50, each: true)"],
      "fx(:reverb, :echo)" => ["fx(:reverb, :echo, :each)"] }.each do |wanted, same|
      same.each do |code|
        assert_same "#{wanted} { play :c4, :e4 }", "#{code} { play :c4, :e4 }"
        assert_equal added("#{wanted} { play :c4, :e4 }"), added("#{code} { play :c4, :e4 }"), code
      end
    end
  end

  def test_only_around_plays
    ["play(:c4).plus(12, :each)", "play(:c4) { reverse :each }", "play(:c4).every(cycle: 2).synth(:fm, :each)",
     "play(:c4).up(1, each: true)"].each do |code|
      assert_equal "each is for several plays, such as reverse(:each) { play :c4, :e4 }, or " \
                   "play(riff).reverse(:each) for those of a phrase. Here there is only one",
                   error_from(code)[:error], code
    end
  end

  def test_wrong_values
    assert_match(/wrong number of arguments/, error_from("reverse(:foo) { play :c4 }")[:error])
    assert_match(/wrong number of arguments/, error_from("plus(12, :foo) { play :c4 }")[:error])
  end
end
