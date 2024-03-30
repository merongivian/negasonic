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
      sv_open_slot slot_number
      block.call
      sv_close_slot slot_number
    end

    def sunvox_universe(slot_number = 0, &block)
      sunvox do
        slot slot_number, &block
      end
    end
  end
end
