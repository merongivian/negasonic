require 'async'

module Supersonic
  class Transport
    include Supersonic::Sunvox::DLL

    attr_reader :bpm, :state, :ticks_per_second, :scheduler_task

    def initialize
      @bpm = 120.0
      @state = :stopped
      @start_ticks = nil
      @pause_ticks = 0
      @scheduled_events = []
      @repeating_events = []
      @ticks_per_second = sv_get_ticks_per_second
      @scheduler_task = nil
    end

    # Time conversion methods (like Tone.js)
    def now
      return 0.0 if @start_ticks.nil?
      current_ticks = sv_get_ticks
      elapsed_ticks = current_ticks - @start_ticks - @pause_ticks
      elapsed_ticks.to_f / @ticks_per_second
    end

    def bpm=(new_bpm)
      @bpm = new_bpm.to_f
      puts "BPM set to #{@bpm}"
    end

    def beats_to_seconds(beats)
      beats * 60.0 / @bpm
    end

    def seconds_to_beats(seconds)
      seconds * @bpm / 60.0
    end

    def bars_to_seconds(bars, time_signature = 4)
      beats_to_seconds(bars * time_signature)
    end

    # Transport control (like Tone.Transport)
    def start(time = nil)
      return if @state == :started

      if time
        schedule_once(time) { internal_start }
      else
        internal_start
      end
    end

    def stop(time = nil)
      if time
        schedule_once(time) { internal_stop }
      else
        internal_stop
      end
    end

    def pause(time = nil)
      return if @state != :started

      if time
        schedule_once(time) { internal_pause }
      else
        internal_pause
      end
    end

    # Scheduling methods (like Tone.js)
    def schedule(callback, time)
      @scheduled_events << {
        time: time,
        callback: callback,
        type: :once,
        id: generate_id
      }
      @scheduled_events.sort_by! { |event| event[:time] }
    end

    def schedule_once(time, &block)
      schedule(block, time)
    end

    def schedule_repeat(interval, start_time = 0, &block)
      event = {
        callback: block,
        interval: interval,
        start_time: start_time,
        next_time: start_time,
        type: :repeat,
        id: generate_id
      }
      @repeating_events << event
      event[:id]
    end

    def cancel(id = nil)
      if id
        @scheduled_events.delete_if { |event| event[:id] == id }
        @repeating_events.delete_if { |event| event[:id] == id }
      else
        @scheduled_events.clear
        @repeating_events.clear
      end
    end

    private

    def internal_start
      if @state == :paused
        # Resume from pause
        current_ticks = sv_get_ticks
        @pause_ticks = current_ticks - @pause_ticks
        @state = :started
        sv_resume(0) if respond_to?(:sv_resume)
      else
        # Fresh start
        @start_ticks = sv_get_ticks
        @pause_ticks = 0
        @state = :started
        sv_set_autostop(0, 0)
        sv_play(0)
      end

      start_scheduler
      puts "Transport started at tick #{@start_ticks}"
    end

    def internal_stop
      @state = :stopped
      @start_ticks = nil
      @pause_ticks = 0
      stop_scheduler
      sv_set_autostop(0, 1)

      # Reset all repeating events
      @repeating_events.each { |event| event[:next_time] = event[:start_time] }

      puts "Transport stopped"
    end

    def internal_pause
      return unless @state == :started

      @state = :paused
      current_ticks = sv_get_ticks
      @pause_ticks = current_ticks - @start_ticks - @pause_ticks
      stop_scheduler
      sv_pause(0) if respond_to?(:sv_pause)
      puts "Transport paused"
    end

    def start_scheduler
      return if @scheduler_task&.running?

      @scheduler_task = Async do
        while @state == :started
          begin
            process_scheduled_events
            Async::Task.current.sleep(0.001) # 1ms precision - much tighter than before
          rescue => e
            puts "Scheduler error: #{e.message}"
          end
        end
      end
    end

    def stop_scheduler
      @scheduler_task&.stop
      @scheduler_task = nil
    end

    def process_scheduled_events
      current_time = now
      look_ahead = 0.01 # 10ms look ahead for tighter timing

      # Process one-time events
      @scheduled_events.delete_if do |event|
        if event[:time] <= current_time + look_ahead
          schedule_at_precise_time(event[:callback], event[:time], current_time)
          true # Remove from array
        end
      end

      # Process repeating events
      @repeating_events.each do |event|
        while event[:next_time] <= current_time + look_ahead
          schedule_at_precise_time(event[:callback], event[:next_time], current_time)
          event[:next_time] += event[:interval]
        end
      end
    end

    def schedule_at_precise_time(callback, scheduled_time, current_time)
      if scheduled_time <= current_time + 0.005 # Within 5ms, execute immediately
        callback.call(scheduled_time) if callback.respond_to?(:call)
      else
        # For future execution, calculate precise delay
        delay = scheduled_time - current_time
        Async do
          Async::Task.current.sleep(delay)
          callback.call(scheduled_time) if callback.respond_to?(:call)
        end
      end
    end

    def generate_id
      @id_counter ||= 0
      @id_counter += 1
    end
  end
end
