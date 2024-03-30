module Supersonic
  module Sunvox
    class Module
      include Supersonic::Sunvox::DLL

      def initialize(name: nil, filepath: nil, slot_number: , type: nil, x: 0, y: 0, z: 0)
        @slot_number = slot_number

        @module_number =
          if name && type
            lock { sv_new_module @slot_number, type, name, x, y, z }
          elsif name
            sv_find_module @slot_number, name
          elsif filepath
            File.open(filepath) do |f|
              lock do
                sv_load_module_from_memory(
                  @slot_number, f.read, f.size, x, y, z
                )
              end
            end
          else
            p 'bad arguments, couldnt process module creation'
          end
      end

      def ctl_count
        @ctl_count ||= sv_get_number_of_module_ctls @slot_number, @module_number
      end

      def ctl_name(ctl_num)
        sv_get_module_ctl_name @slot_number, @module_number, ctl_num
      end

      def ctl_num(name)
        number = all_ctls[name]

        if number.nil?
          raise "controller #{name} not found in module, this are existing controllers: #{all_ctl_names.join(', ')}"
        end

        number
      end

      def all_ctl_names
        all_ctls.keys
      end

      def all_ctls
        @all_ctls ||= (1..ctl_count).each_with_object({}) do |number, names_with_numbers|
          names_with_numbers[ctl_name(number)] = number
        end
      end

      def get_ctl_value(ctl_num, scale: 0)
        sv_get_module_ctl_value @slot_number, @module_number, ctl_num, scale
      end

      def connect(destination = 0)
        lock do
          sv_connect_module @slot_number, @module_number, destination.to_i
        end
      end

      def disconnect(destination = 0)
        lock do
          sv_disconnect_module @slot_number, @module_number, destination.to_i
        end
      end

      def send_events_immediately
        sv_set_event_t(@slot_number, 2, 0)
      end

      def send_event(track_num: , note: , vel: , ctl: 0, ctl_value: 0)
        controller_num = ctl.is_a?(String) ? ctl_num(ctl) : ctl

        sv_send_event(
          @slot_number,
          track_num,
          note,
          vel,
          @module_number + 1,
          controller_num,
          ctl_value
        )
      end

      def set_value(value, ctl: 0)
        controller_num = ctl.is_a?(String) ? ctl_num(ctl) : ctl

        # last parameter is the scale value. Is set to 2 so it
        # uses the one displayed in the sunvox app
        sv_set_module_ctl_value(
          @slot_number,
          @module_number,
          controller_num,
          value,
          2
        )
      end

      def to_i
        @module_number
      end

      private

      def lock(&block)
        sv_lock_slot @slot_number
        block_return_value = block.call
        sv_unlock_slot @slot_number
        block_return_value
      end
    end
  end
end
