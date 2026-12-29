require "./lc3_vm/*"

module Lc3Vm
  extend self

  alias OpCode = UInt16

  VERSION  = "0.1.0"
  PC_START = UInt16.new(0x3000)

  MEMORY = Memory.new
  REG    = Registry.new
  NOPS   = 16

  enum Revision
    Original
    Rev2019
  end
  @@running : Bool = false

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

  TRAP_VECTOR_BASE = 0x20_u16

  OP_FUNS = [
    ->(instruction : UInt16) { branch(instruction) },                 # 0x0 br
    ->(instruction : UInt16) { add(instruction) },                    # 0x1 add
    ->(instruction : UInt16) { load(instruction) },                   # 0x2 ld
    ->(instruction : UInt16) { store(instruction) },                  # 0x3 st
    ->(instruction : UInt16) { jump_subroutine(instruction) },        # 0x4 jsr
    ->(instruction : UInt16) { and(instruction) },                    # 0x5 and
    ->(instruction : UInt16) { load_from_register(instruction) },     # 0x6 ldr
    ->(instruction : UInt16) { store_from_register(instruction) },    # 0x7 str
    ->(instruction : UInt16) { illegal_opcode(instruction) },         # 0x8 rti
    ->(instruction : UInt16) { not(instruction) },                    # 0x9 not
    ->(instruction : UInt16) { load_indirect(instruction) },          # 0xA ldi
    ->(instruction : UInt16) { store_indirect(instruction) },         # 0xB sti
    ->(instruction : UInt16) { jump(instruction) },                   # 0xC jmp
    ->(instruction : UInt16) { illegal_opcode(instruction) },         # 0xD reserved
    ->(instruction : UInt16) { load_effective_address(instruction) }, # 0xE lea
    ->(instruction : UInt16) { trap(instruction) },                   # 0xF trap
  ]

  def extract_dr(instruction : UInt16) : UInt16
    extract_bits(instruction, high: 11, low: 9)
  end

  def extract_src1(instruction : UInt16) : UInt16
    extract_bits(instruction, high: 8, low: 6)
  end

  def extract_src2(instruction : UInt16) : UInt16
    extract_bits(instruction, high: 2, low: 0)
  end

  private def imm_mode?(instruction : UInt16) : Bool
    bit_set?(instruction, bit: 5)
  end

  private def jsr_mode?(instruction : UInt16) : Bool
    bit_set?(instruction, bit: 11)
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

  def branch(instruction : UInt16) : Nil
    condition = extract_dr(instruction)
    unless (condition & REG[Registers::RCND]).zero?
      REG[Registers::RPC] &+= extract_offset(instruction, size: 9)
    end
  end

  def add(instruction : UInt16) : Nil
    dr = extract_dr(instruction)
    src1 = extract_src1(instruction)

    if imm_mode?(instruction)
      val = extract_value(instruction)
      add_const(dr, src1, val)
    else
      src2 = extract_src2(instruction)
      add_reg(dr, src1, src2)
    end
  end

  def add_reg(dr : UInt16, src1 : UInt16, src2 : UInt16) : Nil
    REG[dr] = REG[src1] &+ REG[src2]
    update_flags(dr)
  end

  def add_const(dr : UInt16, src : UInt16, val : UInt16) : Nil
    REG[dr] = REG[src] &+ val
    update_flags(dr)
  end

  def load(instruction : UInt16) : Nil
    dr = extract_dr(instruction)
    address = REG[Registers::RPC] &+ extract_offset(instruction, size: 9)
    REG[dr] = MEMORY[address]
    update_flags(dr)
  end

  def store(instruction : UInt16) : Nil
    src = extract_dr(instruction)
    offset = extract_offset(instruction, size: 9)
    MEMORY[REG[Registers::RPC] &+ offset] = REG[src]
  end

  def jump_subroutine(instruction : UInt16) : Nil
    REG[Registers::R7] = REG[Registers::RPC]
    REG[Registers::RPC] = if jsr_mode?(instruction)
                            REG[Registers::RPC] &+ extract_offset(instruction, size: 11)
                          else
                            REG[extract_src1(instruction)]
                          end
  end

  def and(instruction : UInt16) : Nil
    dr = extract_dr(instruction)
    src1 = extract_src1(instruction)

    if imm_mode?(instruction)
      val = extract_value(instruction)
      and_const(dr, src1, val)
    else
      src2 = extract_src2(instruction)
      and_reg(dr, src1, src2)
    end
  end

  def and_reg(dr : UInt16, src1 : UInt16, src2 : UInt16) : Nil
    REG[dr] = REG[src1] & REG[src2]
    update_flags(dr)
  end

  def and_const(dr : UInt16, src : UInt16, val : UInt16) : Nil
    REG[dr] = REG[src] & val
    update_flags(dr)
  end

  def load_indirect(instruction : UInt16) : Nil
    dr = extract_dr(instruction)
    memory_pointer = REG[Registers::RPC] &+ extract_offset(instruction, size: 9)
    address = MEMORY[memory_pointer]
    REG[dr] = MEMORY[address]
    update_flags(dr)
  end

  def store_indirect(instruction : UInt16) : Nil
    src = extract_dr(instruction)
    offset = extract_offset(instruction, size: 9)
    address = MEMORY[REG[Registers::RPC] &+ offset]
    MEMORY[address] = REG[src]
  end

  def not(instruction : UInt16) : Nil
    dr = extract_dr(instruction)
    src = extract_src1(instruction)
    REG[dr] = ~REG[src]
    update_flags(dr)
  end

  def load_from_register(instruction : UInt16) : Nil
    dr = extract_dr(instruction)
    baser = extract_src1(instruction)
    address = REG[baser] &+ extract_offset(instruction, size: 6)
    REG[dr] = MEMORY[address]
    update_flags(dr)
  end

  def store_from_register(instruction : UInt16) : Nil
    src = extract_dr(instruction)
    baser = extract_src1(instruction)
    offset = extract_offset(instruction, size: 6)
    address = REG[baser] &+ offset
    MEMORY[address] = REG[src]
  end

  def jump(instruction : UInt16) : Nil
    baser = extract_src1(instruction)
    REG[Registers::RPC] = REG[baser]
  end

  def load_effective_address(instruction : UInt16) : Nil
    dr = extract_dr(instruction)
    REG[dr] = REG[Registers::RPC] &+ extract_offset(instruction, size: 9)
    if revision == Revision::Original
      update_flags(dr)
    end
  end

  def trap(instruction : UInt16) : Nil
    vector = extract_trap_vector(instruction)
    REG[Registers::R7] = REG[Registers::RPC]
    if routine = service_routine?(vector)
      routine.call
    else
      raise UnknownTrap.new(vector: vector, address: current_instruction_address)
    end
  end

  private def service_routine?(vector : UInt16) : Proc(Nil)?
    return if vector < TRAP_VECTOR_BASE

    TRAPS_VECTOR[vector - TRAP_VECTOR_BASE]?
  end

  def operation(instruction : UInt16) : UInt16
    extract_bits(instruction, high: 15, low: 12)
  end

  def illegal_opcode(instruction : UInt16) : NoReturn
    raise IllegalOpcode.new(address: current_instruction_address, opcode: operation(instruction))
  end

  def execute(instruction : UInt16) : Nil
    OP_FUNS[operation(instruction)].call(instruction)
  end

  def update_flags(register : UInt16) : Nil
    if REG[register].zero?
      REG[Registers::RCND] = Flags::FZ.value
    elsif bit_set?(REG[register], bit: 15)
      REG[Registers::RCND] = Flags::FN.value
    else
      REG[Registers::RCND] = Flags::FP.value
    end
  end

  def reset : Nil
    MEMORY.clear
    REG.clear
    REG[Registers::RCND] = Flags::FZ.value
  end

  def stop : Nil
    @@running = false
  end

  def start : Nil
    @@running = true
    REG[Registers::RPC] = PC_START
    REG[Registers::RCND] = Flags::FZ.value
    while @@running
      step()
    end
  end

  def load_image(input : IO) : Nil
    offset = 0_u16
    loop do
      MEMORY[PC_START + offset] = input.read_bytes(UInt16, IO::ByteFormat::LittleEndian)
      offset += 1_u16
    end
  rescue IO::EOFError
  end

  def step : Nil
    instruction = MEMORY[REG[Registers::RPC]]
    REG[Registers::RPC] &+= 1_u16
    execute(instruction)
  end

  def revision : Revision
    {% if flag?(:lc3_2019) %}
      Revision::Rev2019
    {% else %}
      Revision::Original
    {% end %}
  end

  private def current_instruction_address : UInt16
    REG[Registers::RPC] &- 1
  end
end
