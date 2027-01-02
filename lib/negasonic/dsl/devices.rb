# frozen_string_literal: true

module Negasonic
  module DSL
    # The devices of a song, and the ones for notes that change their sound: play(:c4).every(cycle: 4).synth(:kicker)
    # Those changes run again in each turn, so they share the devices that are the same, also with other plays.
    module Devices
      REMEMBERED = 1000 # a song can make new ones all the time
      RINGING = 4 # cycles
      private_constant :REMEMBERED, :RINGING

      # The ones to start with in cycle `number`, with the outer ones first: those of the song's blocks, and of the
      # changes in this cycle and in the last ones, which can still sound. The others are loaded when their notes come.
      def devices_at(number)
        numbers = number.downto([number - RINGING, 0].max)
        used = numbers.flat_map { |one| cycles.flat_map { |cycle| cycle.devices(one) } }.uniq
        Studio::Rack.choose(@devices, used.flat_map { |device| [*device.around, device] })
      end

      # Another synth in the place of `device`, with the settings that `synth` takes, and the attack and release of the
      # note in `envelope`. The effects stay after its own.
      def change_synth(device, envelope, *names, fx: [], **settings)
        once(device, envelope, names, fx, settings) do
          synth = synth_called(*names, **settings).with(envelope)
          shared(synth.into(effects_inside(device.inside, effects_in(fx))))
        end
      end

      # The same synth with more effects, after the ones it has, and before the ones around the play.
      def change_effects(device, *names, **settings)
        raise SongError, "fx needs the name of an effect, such as fx(:reverb)" if names.empty? && settings.empty?

        once(device, names, settings) do
          inside = effects_inside(@scope.effect, effects_from(names, settings))
          shared(device.into(own_effects(device).reduce(inside) { |outer, effect| shared(effect.into(outer)) }))
        end
      end

      private

      def synth_called(name, *switches, volume: 100, **settings)
        Sunvox::SYNTHS.fetch(name).with({ **turned_on(switches), **settings }, volume: volume)
      end

      # The same change gives the same device, in all the turns.
      def once(*change, &) = remember(@changed, [@scope.effect, *change], &)

      def shared(device) = remember(@shared, [device.sound, device.inside]) { device }

      def remember(known, key)
        known.shift if known.size > REMEMBERED
        known[key] ||= yield
      end

      # The sound goes through them from left to right, so the last one is the outer one.
      def effects_inside(outer, effects)
        effects.reverse.reduce(outer) do |around, (name, settings)|
          shared(Sunvox::EFFECTS.fetch(name).with(settings, inside: around))
        end
      end

      # The effects that came after the play, with the outer ones first.
      def own_effects(device) = @scope.effect ? device.around - [*@scope.effect.around, @scope.effect] : device.around

      # The device for the synth in use. A synth needs one for each effect that its notes go into. It also needs one
      # for each attack and release, because in SunVox they change every note of a synth, even those that ring.
      def device_for(envelope)
        device = @scope.synth.with(envelope).into(@scope.effect)
        @synths[[@scope.synth, device.values, @scope.effect]] ||= device.tap { @devices << device }
      end
    end
  end
end
