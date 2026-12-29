# frozen_string_literal: true

module Negasonic
  module DSL
    # Like Alternate, but in no order: choose(:c4, :e4) is one of them at random, each time that its cycle plays.
    # In the same turn it always gives the same one, so that the punchcard can know it early.
    class Choose < Alternate
      def initialize(choices)
        super
        @seed = rand
      end

      def pick(turn)
        Alternate.pick(@choices.sample(random: Random.new([@seed, turn].hash)), turn)
      end
    end
  end
end
