#!/usr/bin/env ruby
require_relative 'lib/supersonic'

puts "Testing drum sequence synchronization..."

sunvox_universe do
  sequencer = Supersonic::Sequencer.new
  
  # Create drum modules
  snare_synth = sequencer.create_module("DrumSynth", "snare_drum", 100, 100)
  tom_synth = sequencer.create_module("DrumSynth", "tom_drum", 200, 100)
  
  puts "Created snare and tom modules"
  
  # Snare pattern: hits on beats 2 and 4 (classic backbeat)
  snare_pattern = [nil, 1, nil, 1]  # _ X _ X
  
  # Tom pattern: syncopated fills
  tom_pattern = [1, nil, 1, nil, nil, 1, nil, 1]  # X _ X _ _ X _ X
  
  puts "Creating snare sequence (4/4 backbeat)..."
  sequencer.create_sequence(:snare_seq, snare_pattern, "4n", :parallel) do |hit, time, index|
    if hit
      puts "  Snare: beat #{index + 1} at #{time.round(2)}s"
      sequencer.trigger_note(38, 100, snare_synth, 0.1, :snare_seq)  # MIDI 38 = snare
    end
  end
  
  puts "Creating tom sequence (syncopated 8th notes)..."
  sequencer.create_sequence(:tom_seq, tom_pattern, "8n", :parallel) do |hit, time, index|
    if hit
      puts "  Tom: 8th #{index + 1} at #{time.round(2)}s"
      sequencer.trigger_note(45, 90, tom_synth, 0.15, :tom_seq)  # MIDI 45 = tom
    end
  end
  
  puts "\nStarting both drum sequences..."
  puts "Snare: quarter note backbeat (beats 2, 4)"
  puts "Tom: eighth note syncopation"
  puts "Listen for 1 minute to check synchronization...\n"
  
  # Start both sequences
  sequencer.start_sequence(:snare_seq)
  sequencer.start_sequence(:tom_seq)
  sequencer.start_playback
  
  # Let them play for 1 minute
  start_time = Time.now
  60.times do |second|
    remaining = 60 - second
    print "\rPlaying... #{remaining} seconds remaining"
    sleep(1)
  end
  
  puts "\n\nStopping sequences..."
  sequencer.stop_playback
  
  puts "Drum sync test completed!"
  puts "Both sequences should have stayed in sync throughout the full minute."
end