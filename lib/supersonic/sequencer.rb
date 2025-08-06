module Supersonic
  class Sequencer
    include Supersonic::Sunvox::DLL

    def initialize
      @sequences = {}
      @transport = Transport.new
    end

    attr_reader :transport

    # Debug sequential timing vs parallel timing
    def debug_timing_comparison
      puts "\n=== Timing Comparison Demo ==="
      
      # Create modules for comparison
      parallel_synth = create_module("Analog generator", "parallel_synth", 100, 100)
      sequential_synth = create_module("Analog generator", "sequential_synth", 200, 100)
      
      # Same melody, different playback modes
      melody_notes = [:C4, :E4, :G4, :C5]
      
      puts "Creating parallel melody (traditional sequencer style)..."
      create_sequence(:parallel_test, melody_notes, "4n", :parallel) do |note, time, index|
        puts "  Parallel: #{note} at #{time.round(2)}s"
        trigger_note(note, 70, parallel_synth, 0.3, :parallel_test) # 0.3s duration but doesn't wait
      end
      
      puts "Creating sequential melody (each note waits for previous to finish)..."
      create_sequence(:sequential_test, melody_notes, "4n", :sequential) do |event_data, time, index|
        note = event_data.is_a?(Hash) ? event_data[:note] : event_data
        duration = event_data.is_a?(Hash) ? event_data[:duration] : 0.8
        puts "  Sequential: #{note} at #{time.round(2)}s for #{duration}s"
        trigger_note(note, 70, sequential_synth, duration, :sequential_test)
      end
      
      puts "\nStarting both sequences simultaneously..."
      puts "Watch the timing difference!\n"
      
      start_sequence(:parallel_test)
      start_sequence(:sequential_test)
      start_playback
      
      puts "Parallel plays: C4 at 0s, E4 at 0.5s, G4 at 1s, C5 at 1.5s (regular intervals)"
      puts "Sequential plays: C4 at 0s (0.8s), E4 at 0.8s (0.8s), G4 at 1.6s (0.8s), C5 at 2.4s (0.8s)"
      puts "\nLet it play for 10 seconds to hear the difference..."
      
      sleep(10)
      stop_playback
    end

    # Create melodic sequences with custom durations per note
    def phrase(name, notes_with_durations, **opts)
      # notes_with_durations = [
      #   {note: :C4, duration: 0.5},  # Half second
      #   {note: :E4, duration: 0.25}, # Quarter second  
      #   {note: :G4, duration: 1.0}   # Full second
      # ]
      module_id = opts[:synth] || 1
      
      sequence = create_sequential_sequence(name, notes_with_durations) do |event_data, time, index|
        note = event_data[:note]
        duration = event_data[:duration]
        
        next if note.nil? || note == "~" || note == :rest
        
        velocity = opts[:velocity] || 70
        trigger_note(note, velocity, module_id, duration, name)
      end
      
      start_sequence(name) if opts[:start] != false
      sequence
    end

    def create_module(type, name, x = 0, y = 0)
      module_obj = Supersonic::Sunvox::Module.new(
        type: type, 
        slot_number: 0, 
        name: name
      )
      module_obj.connect
      module_obj
    end

    def connect_modules(from_module, to_module)
      Supersonic::Sunvox::DLL.sv_connect_module(0, from_module.to_i, to_module.to_i)  
      puts "Connected module #{from_module} to #{to_module}"
    end

    def create_sequence(name, events, subdivision = "4n", mode = :parallel, &callback)
      # Store sequences for later use
      @sequences[name] = {
        events: events,
        subdivision: subdivision,
        mode: mode,
        callback: callback,
        active: false,
        modules_used: []
      }
    end

    def create_sequential_sequence(name, events, subdivision = "4n", &callback)
      create_sequence(name, events, subdivision, :sequential, &callback)
    end

    def start_sequence(name)
      return unless @sequences[name]
      
      sequence = @sequences[name]
      sequence[:active] = true
      
      if sequence[:mode] == :sequential
        start_sequential_transport_playback(name, sequence)
      else
        start_parallel_transport_playback(name, sequence)
      end
      
      puts "Started sequence: #{name}"
    end

    def start_sequential_transport_playback(name, sequence)
      # For sequential playback, schedule events with cumulative timing
      current_time = 0.0
      
      # Create a repeating cycle
      cycle_duration = 0.0
      sequence[:events].each do |event|
        if event.is_a?(Hash)
          cycle_duration += event[:duration] || subdivision_to_seconds(sequence[:subdivision])
        else
          cycle_duration += subdivision_to_seconds(sequence[:subdivision])
        end
      end
      
      # Schedule the pattern to repeat
      sequence[:repeat_id] = @transport.schedule_repeat(
        proc { play_sequential_cycle(name, sequence) },
        cycle_duration,
        0.0
      )
    end

    def start_parallel_transport_playback(name, sequence)
      # For parallel playback, schedule events at regular intervals
      interval = subdivision_to_seconds(sequence[:subdivision])
      pattern_length = sequence[:events].length * interval
      
      # Schedule each step in the pattern
      sequence[:events].each_with_index do |event, index|
        step_time = index * interval
        
        # Schedule this step to repeat every pattern cycle
        @transport.schedule_repeat(
          proc { |time| 
            if sequence[:active] && event && event != "~" && event != :rest
              sequence[:callback].call(event, time, index)
            end
          },
          pattern_length,  # Repeat every pattern length
          step_time        # Start at this step's offset
        )
      end
    end

    def play_sequential_cycle(name, sequence)
      return unless sequence[:active]
      
      current_offset = 0.0
      sequence[:events].each_with_index do |event, index|
        if event.is_a?(Hash)
          duration = event[:duration] || subdivision_to_seconds(sequence[:subdivision])
          @transport.schedule(
            proc { |time| sequence[:callback].call(event, time, index) if sequence[:active] },
            @transport.now + current_offset
          )
          current_offset += duration
        elsif event && event != "~" && event != :rest
          duration = subdivision_to_seconds(sequence[:subdivision])
          @transport.schedule(
            proc { |time| sequence[:callback].call(event, time, index) if sequence[:active] },
            @transport.now + current_offset
          )
          current_offset += duration
        else
          # Rest - just advance time
          current_offset += subdivision_to_seconds(sequence[:subdivision])
        end
      end
    end

    def trigger_note(note, velocity, module_obj, duration, sequence_name = nil)
      note_num = note_name_to_number(note.to_s)
      
      # Track which modules are used in this sequence
      if sequence_name && @sequences[sequence_name]
        @sequences[sequence_name][:modules_used] << module_obj unless @sequences[sequence_name][:modules_used].include?(module_obj)
      end
      
      # Send note off for any previous note on this module
      module_obj.send_event(track_num: 0, note: 128, vel: 0)
      
      # Send note on
      module_obj.send_event(track_num: 0, note: note_num, vel: velocity)
    end

    def start_playback
      @transport.start
    end

    def stop_playback
      @transport.stop
      
      # Stop all sequences and send note-off events to their specific modules
      @sequences.each do |name, seq| 
        seq[:active] = false
        @transport.cancel(seq[:repeat_id]) if seq[:repeat_id]
        seq[:modules_used].each do |module_obj|
          module_obj.send_event(track_num: 0, note: 128, vel: 0)
        end
      end
    end

    def set_bpm(bpm)
      @transport.bpm = bpm
    end

    def current_time_in_seconds
      @transport.now
    end

    def subdivision_to_seconds(subdivision, bpm = nil)
      bpm ||= @transport.bpm
      case subdivision
      when "1n"  then 4.0 * 60.0 / bpm  # Whole note
      when "2n"  then 2.0 * 60.0 / bpm  # Half note
      when "4n"  then 1.0 * 60.0 / bpm  # Quarter note
      when "8n"  then 0.5 * 60.0 / bpm  # Eighth note
      when "16n" then 0.25 * 60.0 / bpm # Sixteenth note
      when "32n" then 0.125 * 60.0 / bpm # Thirty-second note
      else
        subdivision.to_f
      end
    end

    def note_name_to_number(note_name)
      note_map = {
        'C' => 0, 'C#' => 1, 'DB' => 1, 'D' => 2, 'D#' => 3, 'EB' => 3,
        'E' => 4, 'F' => 5, 'F#' => 6, 'GB' => 6, 'G' => 7, 'G#' => 8,
        'AB' => 8, 'A' => 9, 'A#' => 10, 'BB' => 10, 'B' => 11
      }
      
      match = note_name.upcase.match(/([A-G][#B]?)(\d+)/)
      return 60 unless match
      
      note, octave = match[1], match[2].to_i
      base_note = note_map[note] || 0
      (octave + 1) * 12 + base_note
    end
  end
end