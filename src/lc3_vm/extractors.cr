module Lc3Vm
  module Extractors
    def extract_dr(instruction : UInt16) : UInt16
      extract_bits(instruction, high: 11, low: 9)
    end

    def extract_src1(instruction : UInt16) : UInt16
      extract_bits(instruction, high: 8, low: 6)
    end

    def extract_src2(instruction : UInt16) : UInt16
      extract_bits(instruction, high: 2, low: 0)
    end

    def extract_value(instruction : UInt16) : UInt16
      val = extract_bits(instruction, high: 4, low: 0)
      unless bit_set?(instruction, bit: 4)
        return val
      end

      0xFFF0_u16 + (val & 0x000F)
    end

    def extract_offset(instruction : UInt16, size : UInt16) : UInt16
      sign_extended(instruction, bit_count: size)
    end

    def extract_trap_vector(instruction : UInt16) : UInt16
      extract_bits(instruction, high: 7, low: 0)
    end

    private def sign_extended(value : UInt16, bit_count : UInt16) : UInt16
      mask_width = bit_count
      mask = (1_u16 << mask_width) - 1_u16
      if bit_set?(value, bit: bit_count - 1)
        (value & mask) | ~mask
      else
        value & mask
      end
    end

    private def extract_bits(bit_value : UInt16, high : UInt16, low : UInt16) : UInt16
      raise ArgumentError.new "high (#{high}) must not be below low (#{low})" if high < low

      mask_width = high - low + 1
      mask = (1 << mask_width) - 1
      (bit_value >> low) & mask
    end

    private def bit_set?(instruction : UInt16, bit : UInt16) : Bool
      extract_bits(instruction, high: bit, low: bit).positive?
    end

    private def imm_mode?(instruction : UInt16) : Bool
      bit_set?(instruction, bit: 5)
    end

    private def jsr_mode?(instruction : UInt16) : Bool
      bit_set?(instruction, bit: 11)
    end
  end
end
