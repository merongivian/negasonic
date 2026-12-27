# frozen_string_literal: true

module Negasonic
  module DSL
    # The effects of an instrument, in order: fx { reverb wet: 80; distortion }
    # The block runs inside this object, which has one method for each effect in the catalog. Each
    # call adds a Device to the end of the list.
    class EffectsSet
      attr_reader :devices

      def initialize(names = [])
        @devices = []
        names.each { |name| add(name) }
      end

      EFFECTS.each_key do |name|
        define_method(name) { |**settings| add(name, settings) }
      end

      def add(name, settings = {})
        @devices << EFFECTS.fetch(name).with(settings)
      end
    end
  end
end
