module Lc3Vm
  TRAPS_VECTOR = [
    Traps.get_char,
    Traps.put_char,
    Traps.puts_word,
    Traps.get_char_echo,
    Traps.puts_byte,
    Traps.halt,
    Traps.get_word,
    Traps.put_word,
  ]

  module Traps
    extend self

    WORD_INPUT_RANGE = Int16::MIN.to_i32..UInt16::MAX.to_i32

    def get_char : Proc(Nil)
      -> {
        REG[Registers::R0] = read_char
        nil
      }
    end

    def put_char : Proc(Nil)
      -> {
        STDOUT.print(low_byte(REG[Registers::R0]).chr)
        STDOUT.flush
      }
    end

    def puts_word : Proc(Nil)
      -> {
        address = REG[Registers::R0]
        until MEMORY[address].zero?
          STDOUT.print(low_byte(MEMORY[address]).chr)
          address += 1
        end
        STDOUT.flush
      }
    end

    def get_char_echo : Proc(Nil)
      -> {
        REG[Registers::R0] = read_char
        put_char.call
      }
    end

    def puts_byte : Proc(Nil)
      -> {
        address = REG[Registers::R0]
        loop do
          low, high = bytes_of(MEMORY[address])
          break if low.zero?
          STDOUT.print(low.chr)
          break if high.zero?
          STDOUT.print(high.chr)
          address += 1
        end
        STDOUT.flush
      }
    end

    def halt : Proc(Nil)
      -> { Lc3Vm.stop }
    end

    def get_word : Proc(Nil)
      -> {
        REG[Registers::R0] = read_word
        nil
      }
    end

    def put_word : Proc(Nil)
      -> {
        STDOUT.print(REG[Registers::R0])
        STDOUT.flush
      }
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
      (with_stdin(&.read_byte) || 0_u8).to_u16
    end

    private def read_word : UInt16
      line = STDIN.gets(chomp: true) || raise InputReadError.new("Unexpected end of input")
      number = line.to_i32?
      if number && WORD_INPUT_RANGE.includes?(number)
        number.to_u16!
      else
        raise InputReadError.new("Invalid input: #{line}")
      end
    end

    private def with_stdin(& : IO::FileDescriptor -> T) : T forall T
      if STDIN.tty?
        STDIN.raw { yield STDIN }
      else
        yield STDIN
      end
    end
  end
end
