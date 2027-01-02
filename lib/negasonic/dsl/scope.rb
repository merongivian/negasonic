# frozen_string_literal: true

module Negasonic
  module DSL
    # What a `play` uses at some point of the song: the effect around it, the synth, and the cycle with its
    # attack and release. `punchcard` is the synth's, if it has one. `lines` are those of the pattern whose block
    # it's in, such as an alternate. `around` are the patterns around its cycles, such as an every, or nil where
    # a cycle can't go. `frozen` is how many cycles a freeze around it lasts, or nil without one. `followed` are the
    # calls of the patterns around it with another one after a dot, as in every(cycle: 4).sometimes. `changes` are
    # those around it, such as a rhythm or a plus, with the inner ones first. `sustain` is that of a phrase.
    # `phrases` is how many of them it's in, and `joined` how many blocks whose notes change as one list.
    # `each` makes one list of each play, for the blocks with :each, with the inner ones first.
    # `positions` are what the numbers are in the scale around them, if there is one.
    Scope = Data.define(:effect, :synth, :cycle, :envelope, :punchcard, :lines, :around, :frozen, :followed, :changes,
                        :sustain, :phrases, :joined, :each, :positions) do
      # What changes with the options of a play.
      def for_play(sustain: nil, attack: nil, release: nil, scale: nil)
        { sustain: sustain.nil? ? self.sustain : sustain, positions: Positions.from(scale) || positions,
          envelope: envelope.merge({ attack: attack, release: release }.compact) }
      end

      # The notes of a play, with pitches in place of its positions. The numbers of the drums are sounds.
      def notes_for(notes) = positions && synth.pitch(60) ? positions.notes_for(notes) : notes
    end
  end
end
