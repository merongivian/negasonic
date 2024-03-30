require 'forwardable'

module Supersonic
  class Module
    extend Forwardable

    def_delegators :@sunvox_module, :connect, :disconnect, :send_event

    def initialize(slot_number, name:, type:)
      @slot_number = slot_number
      @sunvox_module = Supersonic::Sunvox::Module.new(
        slot_number: @slot_number,
        name: name,
        type: type
      )
    end
  end
end
