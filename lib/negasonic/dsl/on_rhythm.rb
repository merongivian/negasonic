# frozen_string_literal: true

module Negasonic
  module DSL
    # In the block of a play, its next notes on each x: rhythm("x..x") { it.reverse }
    # Its block changes those notes, and the rhythm stays. See Rhythm.
    class OnRhythm < Maybe
      def initialize(note, *rhythm)
        super(note, 1)
        @hits, @of = rhythm
      end

      def versions = 1
      def version(_turn, _luck) = 0

      def change(_version)
        placed = in_rhythm(note)
        hits = placed.select(&:sounds?)
        hits.empty? ? placed : Share.fill(in_rhythm(yield(hits)), Share.sum(note))
      end

      private

      def in_rhythm(notes) = notes.rhythm(@hits, of: @of)
    end
  end
end
