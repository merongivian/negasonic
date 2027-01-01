# frozen_string_literal: true

module Negasonic
  module DSL
    # Finds the synth for the notes that change to another one: play(:c4, :e4).every(cycle: 4).synth(:kicker)
    module OtherSynth
      # It has the settings and effects that `synth` takes, inside the effects that were around the play. The changes
      # run again in each turn, so it's the same one each time, also for other plays.
      def find_device(name, *switches, volume: 100, fx: [], **settings)
        written = Code::WrittenNote.plain([name, *switches]) + [volume, fx, settings, @scope.effect]
        others = @other_synths ||= {}
        others[written] ||= {
          synth: Sunvox::SYNTHS.fetch(name).with({ **turned_on(switches), **settings }, volume: volume),
          effect: add_effects(effects_in(fx).reverse)
        }
        scoped(**others[written]) { device_for(@scope.envelope) }
      end
    end
  end
end
