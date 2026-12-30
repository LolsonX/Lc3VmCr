module Lc3Vm
  class Error < Exception
    module HexFormatter
      private def hex(value : UInt16, *, digits : Int32) : String
        value.to_s(16, upcase: true).rjust(digits, '0')
      end
    end
  end

  class InputReadError < Error; end

  class IllegalOpcode < Error
    include HexFormatter
    getter opcode : UInt16
    getter address : UInt16

    def initialize(*, @opcode : UInt16, @address : UInt16)
      super("illegal opcode: x#{hex(opcode, digits: 1)} at address: x#{hex(address, digits: 4)}")
    end
  end

  class UnknownTrap < Error
    include HexFormatter
    getter vector : UInt16
    getter address : UInt16

    def initialize(*, @vector : UInt16, @address : UInt16)
      super("unknown trap vector x#{hex(vector, digits: 2)} at address: x#{hex(address, digits: 4)}")
    end
  end

  class InvalidImage < Error; end
end
