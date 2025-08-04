require 'ffi'

module Supersonic
  module Sunvox
    module DLL
      lib_path = File.expand_path(__dir__ << "/../../../ext")

      extend FFI::Library

      ffi_lib ["#{lib_path}/sunvox.dylib"]

      attach_function :sv_init, [ :string, :int, :int, :uint32 ], :int
      attach_function :sv_deinit, [], :int
      attach_function :sv_open_slot, [ :int ], :int
      attach_function :sv_lock_slot, [ :int ], :int
      attach_function :sv_unlock_slot, [ :int ], :int
      attach_function :sv_close_slot, [ :int ], :int
      attach_function :sv_new_module, [ :int, :string, :string, :int, :int, :int ], :int
      attach_function :sv_load_module_from_memory, [ :int, :pointer, :uint32_t, :int, :int, :int ], :int
      attach_function :sv_get_current_line, [:int], :int
      attach_function :sv_get_number_of_module_ctls, [ :int, :int ], :int
      attach_function :sv_get_module_ctl_name, [ :int, :int, :int ], :string
      attach_function :sv_get_module_ctl_value, [ :int, :int, :int, :int ], :int
      attach_function :sv_get_module_ctl_min, [ :int, :int, :int, :int ], :int
      attach_function :sv_get_module_ctl_max, [ :int, :int, :int, :int ], :int
      attach_function :sv_set_module_ctl_value, [ :int, :int, :int, :int, :int ], :int
      attach_function :sv_connect_module, [ :int, :int, :int ], :int
      attach_function :sv_disconnect_module, [ :int, :int, :int ], :int
      attach_function :sv_play, [:int], :int
      attach_function :sv_find_module, [ :int, :string ], :int
      attach_function :sv_send_event, [ :int, :int, :int, :int, :int, :int, :int ], :int
      attach_function :sv_set_event_t, [ :int, :int, :int], :int
      attach_function :sv_load_from_memory, [ :int, :pointer, :uint32_t ], :int
      attach_function :sv_set_autostop, [:int, :int], :int
      attach_function :sv_get_ticks, [], :uint32
      attach_function :sv_get_ticks_per_second, [], :uint32
    end
  end
end
