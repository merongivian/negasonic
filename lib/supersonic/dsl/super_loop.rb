module Supersonic
  module DSL
    class SuperLoop
      include Supersonic::Sunvox::DLL

      @threads = []
      @start_tick = nil

      class << self
        def add(name, &block)
          @threads << Thread.new do
            loop do
              new(name).instance_eval(&block)
            end
          end
        end

        def run_all
          @start_tick = Supersonic::Sunvox::DLL.sv_get_ticks
          @threads.each(&:join)
        end

        def start_tick
          @start_tick
        end
      end

      def initialize(name)
        @name = name
        @synth = Supersonic::Sunvox::Module.new(type: 'Analog generator', slot_number: 0, name: @name).tap(&:connect)
      end

      def use_synth(synth_type)
        @synth = Supersonic::Sunvox::Module.new(type: synth_type, slot_number: 0, name: @name).tap(&:connect)
      end

      def use_synth_defaults(...)
        @synth.set_ctrls(...)
      end

      def play(note, vel: 0, **opts)
        @synth.send_event(track_num: 1, note:, vel:, **opts)
      end
    end
  end
end
