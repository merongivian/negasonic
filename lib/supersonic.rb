# frozen_string_literal: true

require_relative "supersonic/sunvox_synth/dll"
require_relative "supersonic/sunvox_synth/module"
require_relative "supersonic/sunvox_synth/slot"

require_relative "supersonic/version"
require_relative "supersonic/dsl"

extend Supersonic::DSL

def play_me
  with_sunvox_init do
    with_slot 0 do
      with_module(name: 'beep2', type: 'Analog generator') do
        connect

        send_event(track_num: 0, note: 60, vel: 128, ctl: 'Waveform', ctl_value: 25)
        sleep 2
        #send_event(track_num: 0, note: 20, vel: 128, ctl: 'Osc2 volume', ctl_value: 50)
        sleep 2
      end

      #sleep 1

      #filepath = File.expand_path(__dir__ << "/../../ext") << "/organ.sunsynth"

      #with_module(filepath: filepath) do
        #connect
        #send_event(track_num: 0, note: 60, vel: 128)
        #sleep 1
        #send_event(track_num: 0, note: 128, vel: 0)
      #end

      #generator = set_module(name: 'beep2', type: 'Analog generator')
      #flanger = set_module(name: 'flanger', type: 'Flanger')
      #reverb = set_module(name: 'reverb', type: 'Reverb')

      #chain(generator, reverb, flanger)
      #chain(generator)
      #generator.connect(reverb)
      #reverb.connect(flanger)
      #flanger.connect
      #generator.connect

      #generator.send_event(track_num: 0, note: 60, vel: 128)
      #reverb.send_event(track_num: 0, note: 0, vel: 0, ctl: 3, ctl_value: 100)
      #sleep 1
      #generator.send_event(track_num: 0, note: 128, vel: 0)
      #sleep 1
      #generator.send_event(track_num: 0, note: 64, vel: 128)
      #flanger.send_event(track_num: 0, note: 0, vel: 0, ctl: 2, ctl_value: 500)
      #sleep 3
      #generator.send_event(track_num: 0, note: 128, vel: 0)
    end
  end
end
