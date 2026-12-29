module Instructions
  extend self

  REGISTER_WIDTH = 3_u16

  def add_imm(dr : UInt16, src1 : UInt16, val : UInt16) : UInt16
    dr = register_field(value: dr, position: 9)
    src1 = register_field(value: src1, position: 6)
    val &= build_mask(width: 5)
    (0x1000 | dr | src1 | val | 1_u16 << 5).to_u16
  end

  def add_reg(dr : UInt16, src1 : UInt16, src2 : UInt16) : UInt16
    dr = register_field(value: dr, position: 9)
    src1 = register_field(value: src1, position: 6)
    src2 = register_field(value: src2, position: 0)
    (0x1000 | dr | src1 | src2).to_u16
  end

  def and_imm(dr : UInt16, src1 : UInt16, val : UInt16) : UInt16
    dr = register_field(value: dr, position: 9)
    src1 = register_field(value: src1, position: 6)
    val &= build_mask(width: 5)
    (0x5000 | dr | src1 | val | 1_u16 << 5).to_u16
  end

  def and_reg(dr : UInt16, src1 : UInt16, src2 : UInt16) : UInt16
    dr = register_field(value: dr, position: 9)
    src1 = register_field(value: src1, position: 6)
    src2 = register_field(value: src2, position: 0)
    (0x5000 | dr | src1 | src2).to_u16
  end

  def load(dr : UInt16, offset : UInt16) : UInt16
    dr = register_field(value: dr, position: 9)
    offset &= build_mask(width: 9)
    (0x2000_u16 | dr | offset).to_u16
  end

  def load_indirect(dr : UInt16, offset : UInt16) : UInt16
    dr = register_field(value: dr, position: 9)
    offset &= build_mask(width: 9)
    (0xA000_u16 | dr | offset).to_u16
  end

  def load_from_register(dr : UInt16, baser : UInt16, offset : UInt16) : UInt16
    dr = register_field(value: dr, position: 9)
    baser = register_field(value: baser, position: 6)
    offset &= build_mask(width: 6)
    (0x6000 | dr | baser | offset).to_u16
  end

  def load_effective_address(dr : UInt16, offset : UInt16) : UInt16
    dr = register_field(value: dr, position: 9)
    offset &= build_mask(width: 9)
    (0xE000 | dr | offset).to_u16
  end

  def not(dr : UInt16, src : UInt16) : UInt16
    dr = register_field(value: dr, position: 9)
    src = register_field(value: src, position: 6)
    (0x9000 | dr | src).to_u16
  end

  def store(source : UInt16, offset : UInt16) : UInt16
    source = register_field(value: source, position: 9)
    offset &= build_mask(width: 9)
    (0x3000 | source | offset).to_u16
  end

  def store_indirect(source : UInt16, offset : UInt16) : UInt16
    source = register_field(value: source, position: 9)
    offset &= build_mask(width: 9)
    (0xB000 | source | offset).to_u16
  end

  def store_from_register(source : UInt16, baser : UInt16, offset : UInt16) : UInt16
    source = register_field(value: source, position: 9)
    baser = register_field(value: baser, position: 6)
    offset &= build_mask(width: 6)
    (0x7000 | source | baser | offset).to_u16
  end

  def jump(baser : UInt16) : UInt16
    baser = register_field(value: baser, position: 6)
    (0xC000 | baser).to_u16
  end

  def jump_to_subroutine_direct(baser : UInt16) : UInt16
    baser = register_field(value: baser, position: 6)
    (0x4000 | baser).to_u16
  end

  def jump_to_subroutine_offset(offset : UInt16) : UInt16
    offset &= build_mask(width: 11)
    (0x4800 | offset).to_u16
  end

  def branch(condition : UInt16, offset : UInt16) : UInt16
    condition = register_field(value: condition, position: 9)
    offset &= build_mask(width: 9)
    (0x0000 | condition | offset).to_u16
  end

  def trap(vector_num : UInt16) : UInt16
    vector_num &= build_mask(width: 8)
    (0xF000 | vector_num).to_u16
  end

  private def build_mask(width : UInt16) : UInt16
    (1_u16 << width) - 1_u16
  end

  private def register_field(value : UInt16, position : UInt16, width : UInt16 = REGISTER_WIDTH) : UInt16
    max_value = build_mask(width)

    raise ArgumentError.new("#{value} cannot be greater than #{max_value}") if value > max_value

    value << position
  end
end
