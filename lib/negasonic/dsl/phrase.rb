# frozen_string_literal: true

module Negasonic
  module DSL
    # Plays with a name: riff = phrase { play :c4, :e4 }. Its block runs each time that the song plays it, always with
    # the same `seed`, so that a random melody stays the same. See Phrases.
    Phrase = Data.define(:block, :seed)
  end
end
