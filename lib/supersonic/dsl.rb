module Supersonic
  module DSL
    include Supersonic::Sunvox::DLL

    def sunvox(&block)
      version = sv_init nil, 44100, 2, 0
      p "version: #{version}"
      block.call
      sv_deinit
    end

    def slot(slot_number, &block)
      Supersonic::Sunvox::Slot.new(slot_number, &block)
    end

    def sunvox_universe(slot_number = 0, &block)
      sunvox do
        slot slot_number do |slot_instance|
          block.call

          Supersonic::DSL::SuperLoop.run_all
        end
      end
    end

    def super_loop(name, &block)
      Supersonic::DSL::SuperLoop.add(name, &block)
    end

    def sequencer
      @sequencer ||= Supersonic::Sequencer.new
    end

    # Delegate sequencer methods
    def debug_timing_comparison
      sunvox_universe { sequencer.debug_timing_comparison }
    end

    def phrase(name, notes_with_durations, **opts)
      sequencer.phrase(name, notes_with_durations, **opts)
    end
  end
end
