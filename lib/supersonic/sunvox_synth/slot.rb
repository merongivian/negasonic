module Supersonic
  module Sunvox
    class Slot
      include Supersonic::Sunvox::DLL

      def initialize(slot_number, &block)
        @slot_number = slot_number
        open(&block)
      end

      def with_module(**opts, &block)
        set_module(**opts).tap do |the_module|
          the_module.instance_eval(&block)
        end
      end

      def set_module(**opts)
        Module.new(slot_number: @slot_number, **opts)
      end

      def chain(*modules)
        last_module_connected = modules.first

        modules.map do |the_module|
          last_module_connected.connect(the_module)
          last_module_connected = the_module
        end

        modules.last.connect
      end

      def load_song(filepath)
        File.open(filepath) do |f|
          sv_load_from_memory(
            @slot_number, f.read, f.size
          )
        end
      end

      private

      def open(&block)
        sv_open_slot @slot_number
        block.call self
        sv_close_slot @slot_number
      end
    end
  end
end
