# frozen_string_literal: true

module Negasonic
  module DSL
    # Several plays that change together, each one as if it was a note:
    # riff = phrase { play :c4, :e4; play :g4 }
    # play(riff) { it.reverse }
    module Phrases
      NO_PLAYS = "This phrase has no plays. They go in its block: phrase { play :c4, :e4 }"
      MOST = 6 # inside each other, because more could stop Ruby in the browser
      TOO_MANY = "Only 6 phrases can be inside each other, and a phrase can't play itself"
      private_constant :NO_PLAYS, :MOST, :TOO_MANY

      # It sounds where the song plays it, like its plays written there.
      def phrase(&block)
        raise SongError, "phrase needs plays in a block, such as riff = phrase { play :c4, :e4 }" unless block

        Phrase.new(block, rand(2**64))
      end

      private

      # Its plays as one line, which lasts as long as all of them. In a freeze, its random things are those of the
      # freeze. The changes around it are for all of it, so its plays don't get them.
      def line_of(phrase)
        shares = plays_of(phrase).map do |line|
          PhrasePlay.new(line.is_a?(Share) ? line.note : line, Share.size_of(line), self)
        end
        shares.each(&:calls) # worked out now, because inside the changes of other phrases it takes too much stack
        Share.new(shares, Share.sum(shares), self)
      end

      def plays_of(phrase)
        raise SongError, TOO_MANY if @scope.phrases == MOST

        plays = seeded(@scope.frozen ? rand(2**64) : phrase.seed) do
          scoped(changes: [], each: [], phrases: @scope.phrases + 1) { collect(&phrase.block) }
        end
        plays.empty? ? raise(SongError, NO_PLAYS) : plays
      end
    end
  end
end
