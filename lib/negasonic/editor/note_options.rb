# frozen_string_literal: true

module Negasonic
  module Editor
    # The options of what makes or changes notes, for the editor's Words.
    module NoteOptions
      NUM_OCTAVES = { num_octaves: "how many octaves it covers, normally 1" }.freeze
      OWN_SCALE = { semitones: "your own scale, from its first note: [0, 1.5, 3, 5, 7, 8, 10]" }.freeze
      INVERT = { invert: "moves that many of its lowest notes up an octave" }.freeze
      STEPS = { of: "how many of its notes play in each cycle, normally 4" }.freeze
      CHANCE = { chance: "how often each note plays, 0 to 1, normally 0.5" }.freeze
      EVERY = { cycle: "4 plays in one of each 4 cycles", notes: "in the block of a play, 3 is one of each 3 notes",
                at: "in which ones: 4, [1, 3] or 3..4, normally 1" }.freeze
      SOMETIMES = { chance: "how often it plays, 0 to 1, normally 0.5" }.freeze
      PEEK = { of: "how many parts to cut it into", at: "only these: 1, [1, 3] or 1..3",
               parts: "how many at once" }.freeze
      FREEZE = { seed: "a number for each melody: try others",
                 cycles: "how many random cycles before it repeats, normally 1" }.freeze
      SEED = { seed: "a number for each result, the same each time: try others" }.freeze
      UP = { scale: "for notes that aren't from one: scale(:a3, :major)" }.freeze
      RHYTHM = { of: "how many steps to spread the notes over: rhythm(3, of: 8)" }.freeze
      ALL = { steps: STEPS, maybe: CHANCE, every: EVERY, sometimes: SOMETIMES,
              peek: PEEK, freeze: FREEZE, shuffle: SEED, sample: SEED, rand: SEED,
              up: UP, down: UP, rhythm: RHYTHM,
              own_scale: OWN_SCALE, scale: NUM_OCTAVES,
              chord: { **NUM_OCTAVES, **INVERT }, chord_degree: INVERT }.freeze
    end
  end
end
