module Supersonic
  module DSL
    include Supersonic::Sunvox::DLL

    def with_sunvox_init(&block)
      version = sv_init nil, 44100, 2, 0
      p "version: #{version}"
      block.call
      sv_deinit
    end

    def with_slot(slot_number, &block)
      Supersonic::Sunvox::Slot.new(slot_number) do |slot|
        slot.instance_eval(&block)
      end
    end
  end
end
