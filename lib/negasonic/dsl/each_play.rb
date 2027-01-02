# frozen_string_literal: true

module Negasonic
  module DSL
    # Lets the plays of a phrase change on their own in a block too: play(riff) { it.reverse(:each) }
    # There `it` is one of Ruby's lists, and its methods don't know :each.
    module EachPlay
      %i[plus minus up down repeat reverse shuffle rotate palindrome late synth fx].each do |name|
        define_method(name) do |*arguments, **options, &block|
          return super(*arguments, **options, &block) unless arguments.include?(:each) || options.key?(:each)

          ListChanges.change(self, Change.new(name, caller_locations, arguments, options, block))
        end
      end

      Array.prepend(self)
    end
  end
end
