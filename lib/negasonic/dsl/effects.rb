# frozen_string_literal: true

module Negasonic
  module DSL
    # The effects of a song, around its synths and plays.
    module Effects
      # Sends the sound of everything in the block through an effect: fx(:reverb, wet: 80) { play :c4 }
      # Or through several, with the outer ones first: fx(:reverb, echo: { wet: 80 }) { play :c4 }
      # After a play it's for its notes: play(:c4).fx(:reverb). See Devices.
      def fx(*names, **settings, &block)
        return around_plays(:fx, caller_locations, names, **settings) unless block

        scoped(effect: add_effects(effects_from(names - [:each], settings.except(:each))), &block)
      end

      private

      def turned_on(names) = names.to_h { |name| [name, true] }

      # What `fx` takes, as each effect with its settings.
      def effects_from(names, settings)
        effects = effects_in(names)
        one = effects.one? && settings.values.grep(Hash).empty?
        one ? [more_settings(effects.first, settings)] : effects + settings.to_a
      end

      # Each effect with its settings: [:eq, { echo: { wet: 80 } }] is [[:eq, {}], [:echo, { wet: 80 }]].
      # A setting's name belongs to the effect before it: [:reverb, :freeze] is [[:reverb, { freeze: true }]].
      def effects_in(list)
        [list].flatten.reduce([]) do |effects, fx|
          *before, last = effects
          next [*before, more_settings(last, turned_on([fx]))] if last && setting?(fx, last.first)

          [*before, *[last].compact, *(fx.is_a?(Hash) ? fx : { fx => {} })]
        end
      end

      def more_settings((name, settings), more) = [name, { **settings, **more }]

      # Whether it's a setting of an effect that is on or off. The name of an effect is always the effect.
      def setting?(name, effect)
        !Sunvox::EFFECTS.key?(name) && Sunvox::EFFECTS.fetch(effect).controls[name]&.on_or_off?
      end

      # The outer ones first.
      def add_effects(effects) = effects.reduce(@scope.effect) { |outer, effect| add_effect(*effect, outer) }

      def add_effect(name, settings, outer)
        Sunvox::EFFECTS.fetch(name).with(settings, inside: outer).tap { |device| @devices << device }
      end
    end
  end
end
