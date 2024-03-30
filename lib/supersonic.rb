# frozen_string_literal: true

require_relative "supersonic/sunvox_synth/dll"
require_relative "supersonic/sunvox_synth/module"
require_relative "supersonic/sunvox_synth/slot"

require_relative "supersonic/version"
require_relative "supersonic/dsl"

extend Supersonic::DSL

def play_stuff
  slot_number = 0

  sunvox_universe(slot_number) do
    the_module = Supersonic::Sunvox::Module.new(slot_number: slot_number, name: 'beep2', type: 'Analog generator')
    the_module.connect

    #send_events_immediately
    the_module.set_value(4, ctl: 'Waveform')
    the_module.set_value(1, ctl: 'Sustain')
    the_module.send_event(track_num: 1, note: 60, vel: 0)
    sleep 2
  end
end
