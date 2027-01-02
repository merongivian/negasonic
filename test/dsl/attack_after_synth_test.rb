# frozen_string_literal: true

require "test_helper"

# A play keeps its attack and release when a change around it, or around its phrase, gives it another synth.
class AttackAfterSynthTest < Minitest::Test
  include SongHelpers

  # The synths of the notes in the first cycles, as the values that SunVox gets.
  def synths(code)
    @engine = nil
    messages = run!(code)[:messages] + engine.tick(2.0)
    values = messages.select { |message| message[:do] == "add" }.to_h { |message| message.values_at(:id, :values) }
    messages.select { |message| message[:do] == "note" }.map { |note| values.fetch(note[:id]) }
  end

  OWN = "play :c4, :e4\nplay :g4, :b4, attack: 200, release: 150"
  WANTED = "play(:c4, :e4).synth(:fm)\nplay(:g4, :b4, attack: 200, release: 150).synth(:fm)"

  def test_around_plays
    ["peek(of: 1).synth(:fm)", "steps(of: 4).synth(:fm)", "peek(of: 1).synth(:fm, :each)",
     "every(cycle: 1).synth(:fm)"].each do |around|
      assert_equal synths(WANTED), synths("#{around} do\n#{OWN}\nend"), around
    end
  end

  def test_around_a_phrase
    assert_equal synths(WANTED), synths("riff = phrase do\n#{OWN}\nend\nplay(riff).synth(:fm)")
    assert_equal synths("play(:c4, attack: 200).synth(:fm)"),
                 synths("riff = phrase { play :c4 }\nplay(riff, attack: 200).synth(:fm)")
  end

  def test_the_one_of_a_cycle
    assert_equal synths("cycle(attack: 200) { play(:c4).synth(:fm) }"),
                 synths("peek(of: 1).synth(:fm) { cycle(attack: 200) { play :c4 } }")
  end
end
