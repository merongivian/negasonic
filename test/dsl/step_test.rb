# frozen_string_literal: true

require "test_helper"

# One note in the pattern of a cycle.
class StepTest < Minitest::Test
  DICE = Negasonic::DSL::Dice.new(nil)

  def step = Negasonic::DSL::Step.new(:a_synth, 0.5)

  def test_a_new_one_has_no_note_yet
    assert_equal [:a_synth, 0.5, 0, nil, nil], [step.synth, step.length, step.position, step.note, step.calls]
  end

  def test_a_copy_with_changes_leaves_the_first_one_as_it_was
    first = step
    copy = first.with(note: 37, position: 2)

    assert_equal [:a_synth, 0.5, 2, 37], [copy.synth, copy.length, copy.position, copy.note]
    assert_equal [0, nil], [first.position, first.note]
  end

  def test_rests_and_holds_do_not_sound
    assert_predicate step.with(note: 37), :sounds?
    refute_predicate step.with(note: nil), :sounds?
    refute_predicate step.with(note: :hold), :sounds?
  end

  def test_it_plays_if_all_its_dice_say_so
    always = step.with_chance(1, 0)

    assert always.plays?(DICE, 1)
    refute always.with_chance(0, 0).plays?(DICE, 1)
    assert always.plays?(DICE, 1), "the copy changed the first one"
  end

  def test_the_dice_fall_the_same_way_for_the_same_turn
    maybe = step.with_chance(0.5, 0)
    turns = (0...100).map { |turn| maybe.plays?(DICE, turn) }

    assert_equal(turns, (0...100).map { |turn| maybe.plays?(DICE, turn) })
    assert_equal [false, true], turns.uniq.sort_by(&:to_s)
  end
end
