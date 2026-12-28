module Lc3Vm
  class Memory
    getter :memory

    AVAILABLE_WORDS = 0x10000

    def initialize
      @memory = Array(UInt16).new(AVAILABLE_WORDS, 0)
    end

    def [](address : Number) : UInt16
      @memory[address]
    end

    def [](range : Range) : Array(UInt16)
      @memory[range]
    end

    def []=(address, value) : UInt16
      @memory[address] = value
    end

    def clear
      @memory.fill(0)
    end
  end
end
