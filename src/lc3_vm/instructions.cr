module Lc3Vm
  module Instructions
    enum OpCode
      BRANCH
      ADD
      LOAD
      STORE
      JUMP_SUBROUTINE
      AND
      LOAD_FROM_REGISTER
      STORE_FROM_REGISTER
      RETURN_INTERRUPT
      NOT
      LOAD_INDIRECT
      STORE_INDIRECT
      JUMP
      RESERVED
      LOAD_EFFECTIVE_ADDRESS
      TRAP
    end

    def handle_instruction(instruction : UInt16) : Nil
      case OpCode.new(instruction >> 12)
      in OpCode::BRANCH
        branch(instruction)
      in OpCode::ADD
        add(instruction)
      in OpCode::LOAD
        load(instruction)
      in OpCode::STORE
        store(instruction)
      in OpCode::JUMP_SUBROUTINE
        jump_subroutine(instruction)
      in OpCode::AND
        and(instruction)
      in OpCode::LOAD_FROM_REGISTER
        load_from_register(instruction)
      in OpCode::STORE_FROM_REGISTER
        store_from_register(instruction)
      in OpCode::RETURN_INTERRUPT
        illegal_operation(instruction)
      in OpCode::NOT
        not(instruction)
      in OpCode::LOAD_INDIRECT
        load_indirect(instruction)
      in OpCode::STORE_INDIRECT
        store_indirect(instruction)
      in OpCode::JUMP
        jump(instruction)
      in OpCode::RESERVED
        illegal_operation(instruction)
      in OpCode::LOAD_EFFECTIVE_ADDRESS
        load_effective_address(instruction)
      in OpCode::TRAP
        trap(instruction)
      end
    end

    def branch(instruction : UInt16) : Nil
      condition = extract_dr(instruction)
      unless (condition & registers[Registers::RCND]).zero?
        registers[Registers::RPC] &+= extract_offset(instruction, size: 9)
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
      registers[dr] = registers[src1] &+ registers[src2]
      update_flags(dr)
    end

    def add_const(dr : UInt16, src : UInt16, val : UInt16) : Nil
      registers[dr] = registers[src] &+ val
      update_flags(dr)
    end

    def load(instruction : UInt16) : Nil
      dr = extract_dr(instruction)
      address = registers[Registers::RPC] &+ extract_offset(instruction, size: 9)
      registers[dr] = memory[address]
      update_flags(dr)
    end

    def store(instruction : UInt16) : Nil
      src = extract_dr(instruction)
      offset = extract_offset(instruction, size: 9)
      memory[registers[Registers::RPC] &+ offset] = registers[src]
    end

    def jump_subroutine(instruction : UInt16) : Nil
      registers[Registers::R7] = registers[Registers::RPC]
      registers[Registers::RPC] = if jsr_mode?(instruction)
                                    registers[Registers::RPC] &+ extract_offset(instruction, size: 11)
                                  else
                                    registers[extract_src1(instruction)]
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
      registers[dr] = registers[src1] & registers[src2]
      update_flags(dr)
    end

    def and_const(dr : UInt16, src : UInt16, val : UInt16) : Nil
      registers[dr] = registers[src] & val
      update_flags(dr)
    end

    def load_indirect(instruction : UInt16) : Nil
      dr = extract_dr(instruction)
      memory_pointer = registers[Registers::RPC] &+ extract_offset(instruction, size: 9)
      address = memory[memory_pointer]
      registers[dr] = memory[address]
      update_flags(dr)
    end

    def store_indirect(instruction : UInt16) : Nil
      src = extract_dr(instruction)
      offset = extract_offset(instruction, size: 9)
      address = memory[registers[Registers::RPC] &+ offset]
      memory[address] = registers[src]
    end

    def not(instruction : UInt16) : Nil
      dr = extract_dr(instruction)
      src = extract_src1(instruction)
      registers[dr] = ~registers[src]
      update_flags(dr)
    end

    def load_from_register(instruction : UInt16) : Nil
      dr = extract_dr(instruction)
      baser = extract_src1(instruction)
      address = registers[baser] &+ extract_offset(instruction, size: 6)
      registers[dr] = memory[address]
      update_flags(dr)
    end

    def store_from_register(instruction : UInt16) : Nil
      src = extract_dr(instruction)
      baser = extract_src1(instruction)
      offset = extract_offset(instruction, size: 6)
      address = registers[baser] &+ offset
      memory[address] = registers[src]
    end

    def jump(instruction : UInt16) : Nil
      baser = extract_src1(instruction)
      registers[Registers::RPC] = registers[baser]
    end

    def load_effective_address(instruction : UInt16) : Nil
      dr = extract_dr(instruction)
      registers[dr] = registers[Registers::RPC] &+ extract_offset(instruction, size: 9)
      if revision.original?
        update_flags(dr)
      end
    end

    def trap(instruction : UInt16) : Nil
      vector = extract_trap_vector(instruction)
      registers[Registers::R7] = registers[Registers::RPC]
      if service = Traps::Trap.from_value?(vector)
        handle_trap(service)
      else
        raise UnknownTrap.new(vector: vector, address: current_instruction_address)
      end
    end

    def operation(instruction : UInt16) : UInt16
      extract_bits(instruction, high: 15, low: 12)
    end

    def illegal_operation(instruction : UInt16) : NoReturn
      raise IllegalOpcode.new(address: current_instruction_address, opcode: operation(instruction))
    end
  end
end
