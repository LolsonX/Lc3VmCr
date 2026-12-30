module Lc3Vm
  module Traps
    enum Trap : UInt16
      GET_CHAR      = 0x20
      PUT_CHAR
      PUTS_WORD
      GET_CHAR_ECHO
      PUTS_BYTE
      HALT
      GET_WORD
      PUT_WORD
    end

    WORD_INPUT_RANGE = Int16::MIN.to_i32..UInt16::MAX.to_i32

    def handle_trap(trap : Trap) : Nil
      case trap
      in Trap::GET_CHAR
        get_char
      in Trap::PUT_CHAR
        put_char
      in Trap::PUTS_WORD
        puts_word
      in Trap::GET_CHAR_ECHO
        get_char_echo
      in Trap::PUTS_BYTE
        puts_byte
      in Trap::HALT
        halt
      in Trap::GET_WORD
        get_word
      in Trap::PUT_WORD
        put_word
      end
    end

    def get_char : Nil
      registers[Registers::R0] = read_char
    end

    def put_char : Nil
      output.print(low_byte(registers[Registers::R0]).chr)
      output.flush
    end

    def puts_word : Nil
      address = registers[Registers::R0]
      until memory[address].zero?
        output.print(low_byte(memory[address]).chr)
        address += 1
      end
      output.flush
    end

    def get_char_echo : Nil
      registers[Registers::R0] = read_char
      put_char
    end

    def puts_byte : Nil
      address = registers[Registers::R0]
      loop do
        low, high = bytes_of(memory[address])
        break if low.zero?
        output.print(low.chr)
        break if high.zero?
        output.print(high.chr)
        address += 1
      end
      output.flush
    end

    def halt : Nil
      stop
    end

    def get_word : Nil
      registers[Registers::R0] = read_word
    end

    def put_word : Nil
      output.print(registers[Registers::R0])
      output.flush
    end

    private def bytes_of(word : UInt16) : Tuple(UInt8, UInt8)
      {low_byte(word), high_byte(word)}
    end

    private def low_byte(word : UInt16) : UInt8
      word.to_u8!
    end

    private def high_byte(word : UInt16) : UInt8
      (word >> 8).to_u8!
    end

    private def read_char : UInt16
      (with_raw_input(&.read_byte) || 0_u8).to_u16
    end

    private def read_word : UInt16
      line = input.gets(chomp: true) || raise InputReadError.new("Unexpected end of input")
      number = line.to_i32?
      if number && WORD_INPUT_RANGE.includes?(number)
        number.to_u16!
      else
        raise InputReadError.new("Invalid input: #{line}")
      end
    end

    private def with_raw_input(& : IO -> T) : T forall T
      if (input_descriptor = input).is_a?(IO::FileDescriptor) && input.tty?
        input_descriptor.raw { yield input_descriptor }
      else
        yield input
      end
    end
  end
end
