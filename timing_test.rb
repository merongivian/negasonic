#!/usr/bin/env ruby
require_relative 'lib/supersonic'

puts "Testing timing comparison functionality..."

# Test the debug_timing_comparison method
debug_timing_comparison

puts "\n" + "="*50

# Test the phrase method
puts "Testing phrase method with custom durations..."

sunvox_universe do
  sequencer = Supersonic::Sequencer.new
  
  # Create a synth for the phrase
  phrase_synth = sequencer.create_module("Analog generator", "phrase_synth", 50, 50)
  
  # Test phrase with different note durations
  sequencer.phrase(:test_phrase, [
    {note: :C4, duration: 0.5},   # Half second
    {note: :E4, duration: 0.25},  # Quarter second  
    {note: :G4, duration: 1.0},   # Full second
    {note: "~", duration: 0.3},   # Rest for 0.3 seconds
    {note: :C5, duration: 0.8}    # 0.8 seconds
  ], synth: phrase_synth, velocity: 80)
  
  sequencer.start_playback
  
  puts "Playing phrase with custom durations:"
  puts "C4 (0.5s) -> E4 (0.25s) -> G4 (1.0s) -> rest (0.3s) -> C5 (0.8s)"
  
  sleep(5)
  sequencer.stop_playback
end

puts "\nTiming test completed!"