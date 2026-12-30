module Lc3Vm
  class Machine
    include Revisions
    include Extractors
    include Instructions
    include Traps

    getter registers : Registry
    getter memory : Memory
    getter input : IO
    getter output : IO
    getter? running : Bool = false
    getter initial_program_address : UInt16 = 0x3000_u16

    def initialize(*, @input : IO, @output : IO)
      @registers = Registry.new
      @memory = Memory.new
      registers[Registers::RCND] = Flags::FZ.value.to_u16
    end

    def run : Nil
      registers[Registers::RPC] = initial_program_address
      @running = true
      while running?
        step
      end
    end

    def load_image(image : IO) : Nil
      in_memory_image = IO::Memory.new
      IO.copy(image, in_memory_image)
      in_memory_image.rewind
      validate_image!(in_memory_image)
      format = IO::ByteFormat::BigEndian
      address = in_memory_image.read_bytes(UInt16, format)
      @initial_program_address = address

      word_count = (in_memory_image.size - 2) // 2
      word_count.times do
        memory[address] = in_memory_image.read_bytes(UInt16, format)
        address &+= 1_u16
      end
    end

    def stop : Nil
      @running = false
    end

    def reset : Nil
      @running = false
      @memory = Memory.new
      @registers = Registry.new
      @registers[Registers::RPC] = initial_program_address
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

    private def validate_image!(image)
      image_size = image.size
      raise InvalidImage.new("Image is empty") if image_size.zero?
      raise InvalidImage.new("Invalid byte count: #{image_size}") if image_size.odd?
    end
  end
end
