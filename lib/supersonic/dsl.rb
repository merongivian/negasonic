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
      Supersonic::Sunvox::Slot.new(slot_number) do |slot|
        slot.instance_eval(&block)
      end
    end

    def universe(slot_number = 0, &block)
      sunvox do
        slot slot_number, &block
      end
    end
  end
end
