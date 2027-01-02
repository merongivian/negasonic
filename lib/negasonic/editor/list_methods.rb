# frozen_string_literal: true

module Negasonic
  module Editor
    # What a list of notes can do, for the editor to suggest after a dot.
    module ListMethods
      ALL = {
        reverse: "backwards",
        shuffle: "in a random order: shuffle(seed: 30) keeps it",
        up: "higher in its scale: up(2)",
        down: "lower in its scale: down(2)",
        plus: "some semitones higher: plus(12)",
        minus: "some semitones lower: minus(12)",
        repeat: "each one several times: repeat(2)",
        rhythm: "plays them on each x: rhythm(\"x..x..x.\") or rhythm(3, of: 8)",
        rotate: "starts from the second",
        palindrome: "forwards, and then backwards",
        late: "starting later, by a part of their time: late(0.125)",
        expand: "slower, over several cycles: expand(2)",
        take: "the first ones: take(3)",
        drop: "without the first ones: drop(3)",
        first: "the first one",
        last: "the last one",
        sample: "one at random: sample(seed: 30) keeps it",
        each: "does something with each one",
        map: "a list with each one changed"
      }.freeze
    end
  end
end
