# frozen_string_literal: true

module Negasonic
  module DSL
    # Lets Ruby's random methods for lists take a seed, to give the same each time that the song loads:
    # scale(:a3, :major).shuffle(seed: 30)
    module Seeds
      def self.check(seed)
        raise SongError, "seed must be a whole number, such as seed: 30" unless seed.is_a?(Integer)
      end

      def self.random(seed)
        check(seed)
        Random.new(seed)
      end

      def shuffle(seed: nil, **) = seed ? super(random: Seeds.random(seed)) : super(**)
      def shuffle!(seed: nil, **) = seed ? super(random: Seeds.random(seed)) : super(**)
      def sample(*, seed: nil, **) = seed ? super(*, random: Seeds.random(seed)) : super(*, **)

      Array.prepend(self)
    end
  end
end
