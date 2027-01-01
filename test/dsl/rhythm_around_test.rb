# frozen_string_literal: true

require "test_helper"

# rhythm around lines gives each play in it the rhythm: rhythm("x..x") { play :c4, :e4 }
class RhythmAroundTest < Minitest::Test
  include SongHelpers

  def assert_same(wanted, code, cycles: 3)
    assert_equal notes(wanted, cycles: cycles), notes(code, cycles: cycles), code
  end

  def test_each_play_has_it_in_its_own_time
    assert_equal [[0, 37], [0.375, 39], [0.75, 37]], notes('rhythm("x..x..x.") { play 60, 62 }')
    assert_equal [[0, 37], [0.25, 39], [0.5, 41], [0.75, 42]],
                 notes("rhythm(\"x.x.\") do\nplay 60, 62\nplay 64, 65\nend")
    assert_same "play [60, 62].rhythm(3, of: 8)\nplay [64].rhythm(3, of: 8)",
                "rhythm(3, of: 8) { play 60, 62; play 64 }"
  end

  def test_what_is_outside_of_it_stays
    assert_same "play 60, 62\nplay [64].rhythm(\"x.x\")\nplay 65", "play 60, 62\nrhythm(\"x.x\") { play 64 }\nplay 65"
  end

  def test_a_list_or_a_pattern
    assert_same "play scale(:a3, :major).rhythm(\"x.xx\")", 'rhythm("x.xx") { play scale(:a3, :major) }'
    assert_same 'play [60, alternate(62, 64)].rhythm("x..x")', 'rhythm("x..x") { play 60, alternate(62, 64) }'
    assert_same 'play alternate([60, 62].rhythm("x.x"), [64].rhythm("x.x"))',
                'rhythm("x.x") { alternate { play 60, 62; play 64 } }'
  end

  def test_around_synths_and_cycles
    assert_same "with_synth(:drums) { play [:kick].rhythm(\"x.xx\") }\n" \
                "with_synth(:fm) { play [60, 62].rhythm(\"x.xx\") }",
                'rhythm("x.xx") { with_synth(:drums) { play :kick }; with_synth(:fm) { play 60, 62 } }'
    assert_same 'cycle(expand: 2) { play [60, 62].rhythm("x.x") }', 'rhythm("x.x") { cycle(expand: 2) { play 60, 62 } }'
  end

  # The block of the play changes the melody first.
  def test_a_play_with_a_block
    assert_same 'play [62, 60].rhythm("x..x")', 'rhythm("x..x") { play(60, 62) { every(cycle: 1) { it.reverse } } }'
    assert_same "play(60) { every(cycle: 2, at: 2) { it + 12 } }",
                'rhythm("x") { play(60) { every(cycle: 2, at: 2) { it + 12 } } }'
  end

  def test_one_in_another
    assert_same 'play [60, 62].rhythm("x..x").rhythm("x.x")', 'rhythm("x.x") { rhythm("x..x") { play 60, 62 } }'
  end

  def test_in_a_chain
    wanted = 'every(cycle: 2) { play [60, 62].rhythm("x..x") }'

    ['every(cycle: 2).rhythm("x..x") { play 60, 62 }', 'rhythm("x..x").every(cycle: 2) { play 60, 62 }',
     'rhythm("x..x") { every(cycle: 2) { play 60, 62 } }'].each { |code| assert_same wanted, code, cycles: 4 }
  end

  def test_sustain_and_freeze
    assert_same "play [60, 62].rhythm(\"x.x.\"), sustain: 0.5", 'rhythm("x.x.") { play 60, 62, sustain: 0.5 }'
    song = "freeze(seed: 3, cycles: 2) { rhythm(\"x.xx\") { play choose(60, 62, 64), choose(65, 67) } }"
    first, again = notes(song, cycles: 4).map(&:last).each_slice(6).to_a

    assert_equal first, again
  end

  def test_the_editor_lights_it_up
    result = run!("rhythm(\"x\") do\nplay 60\nend")
    note = (result[:messages] + engine.tick(0.0)).find { |message| message[:do] == "note" }

    assert_includes note[:written].map { |one| result[:places][one] }, [[0, 0], [0, 11]]
  end

  NEEDS_BLOCK = 'rhythm needs a block, or a list before it: rhythm("x..x") { play :c4, :e4 } ' \
                'or [:c4, :e4].rhythm("x..x")'

  def test_mistakes
    { 'rhythm("x..x")' => NEEDS_BLOCK, 'every(cycle: 2).rhythm("x..x")' => NEEDS_BLOCK,
      'rhythm("x-x") { play 60 }' =>
        'A rhythm has an x for each note and a dot for each silence, such as rhythm("x..x")',
      'rhythm("x") { it.reverse }' => "{ |notes| ... } goes in the block of a play: " \
                                      "play(:c4, :e4) { every(cycle: 4) { |notes| notes.reverse } }",
      'play(60) { |notes| rhythm("x") }' => 'Here rhythm goes after the list: notes.rhythm("x..x")',
      'play(60) { |notes| rhythm("x") { notes } }' => 'Here rhythm goes after the list: notes.rhythm("x..x")' }
      .each { |code, message| assert_equal message, error_from(code)[:error], code }
  end
end
