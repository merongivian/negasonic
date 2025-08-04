# frozen_string_literal: true

require_relative "supersonic/sunvox_synth/dll"
require_relative "supersonic/sunvox_synth/module"
require_relative "supersonic/sunvox_synth/module"
require_relative "supersonic/sunvox_synth/slot"

require_relative "supersonic/version"
require_relative "supersonic/dsl"
require_relative "supersonic/dsl/super_loop"

extend Supersonic::DSL

def current_time_in_beats
  bpm = 120
  current_ticks = Supersonic::Sunvox::DLL.sv_get_ticks
  ticks_per_second = Supersonic::Sunvox::DLL.sv_get_ticks_per_second
  elapsed_seconds = (current_ticks - Supersonic::DSL::SuperLoop.start_tick).to_f / ticks_per_second

  # Convert seconds to beats based on BPM
  beats_per_second = bpm / 60.0
  elapsed_seconds * beats_per_second
end

def play_stuff
  slot_number = 0

  #sunvox_universe(slot_number) do
    #Supersonic::Sunvox::DLL.sv_play(0)
    #p "initial time in beats #{current_time_in_beats}"
    #the_module = Supersonic::Sunvox::Module.new(slot_number: slot_number, name: 'beep2', type: 'Analog generator')
    #the_module.connect

    ##send_events_immediately
    ##the_module.set_value(4, ctl: 'Waveform')
    ##the_module.set_value(1, ctl: 'Sustain')
    #the_module.send_event(track_num: 0, note: 60, vel: 0)
    #sleep 2
    #p "time now in beats: #{current_time_in_beats}"
    #p "current line #{current_line}"
    #the_module.send_event(track_num: 0, note: 70, vel: 0)
    #sleep 2
    #p "time now in beats: #{current_time_in_beats}"
    #p "current line #{current_line}"
    #the_module.send_event(track_num: 0, note: 80, vel: 0)
    #sleep 2
    #p "time now in beats: #{current_time_in_beats}"
    #p "current line #{current_line}"
  #end

  sunvox_universe do
    #super_loop('loop 1') do
      #play 60
      #sleep 2
      #use_synth "FM"
      #play 60
      #sleep 2
    #end


    super_loop 'drums' do
      p "before loop time in beats #{current_time_in_beats}"
      use_synth 'DrumSynth'
      play 20
      sleep 2

      p "after loop time in beats: #{current_time_in_beats}"
    end

    #super_loop 'drums 2' do
      #use_synth 'DrumSynth'
      #play 30
      #sleep 1
    #end
  end
end
