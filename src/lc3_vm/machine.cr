module Lc3Vm
  class Machine
    include Revisions
    include Extractors
    include Instructions
    include Traps

    PC_START = 0x3000_u16

    getter registers : Registry
    getter memory : Memory
    getter input : IO
    getter output : IO
    getter? running : Bool = false

    def initialize(*, @input : IO, @output : IO)
      @registers = Registry.new
      @memory = Memory.new
      registers[Registers::RCND] = Flags::FZ.value.to_u16
    end

    def run : Nil
      @running = true
      registers[Registers::RPC] = PC_START
      while running?
        step
      end
    end

    def load_image(image : IO) : Nil
      address = PC_START
      loop do
        memory[address] = image.read_bytes(UInt16, IO::ByteFormat::LittleEndian)
        address &+= 1_u16
      end
    rescue IO::EOFError
    end

    def stop : Nil
      @running = false
    end

    def step : Nil
      instruction = memory[registers[Registers::RPC]]
      registers[Registers::RPC] &+= 1_u16
      execute(instruction)
    end

    def execute(instruction : UInt16) : Nil
      handle_instruction(instruction)
    end

    def update_flags(register : UInt16) : Nil
      if registers[register].zero?
        registers[Registers::RCND] = Flags::FZ.value
      elsif bit_set?(registers[register], bit: 15)
        registers[Registers::RCND] = Flags::FN.value
      else
        registers[Registers::RCND] = Flags::FP.value
      end
    end

    def current_instruction_address : UInt16
      registers[Registers::RPC] &- 1
    end
  end
end
