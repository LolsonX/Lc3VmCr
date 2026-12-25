require "./spec_helper"

describe "ADD: adds two numbers and puts the sum in a destination register" do
  context "given register R1 holds the number 0" do
    context "when the CPU adds the constant 1 to R1 and puts the result in R0 (ADD R0, R1, #1)" do
      before_each { Lc3Vm.execute(InstructionHelper.add_imm(number(Register::R0), number(Register::R1), 1_u16)) }

      it "then R0 holds 1" do
        Lc3Vm::REG[Register::R0].should eq(1_u16)
      end
    end
  end

  context "given register R1 holds the number 1" do
    before_each { Lc3Vm::REG[Register::R1] = 1_u16 }

    context "when the CPU adds the constant 1 to R1 and puts the result in R0 (ADD R0, R1, #1)" do
      before_each { Lc3Vm.execute(InstructionHelper.add_imm(number(Register::R0), number(Register::R1), 1_u16)) }

      it "then R0 holds 2" do
        Lc3Vm::REG[Register::R0].should eq(2_u16)
      end
    end
  end

  context "given register R1 holds -1, stored as 0xFFFF in 16-bit two's complement" do
    before_each { Lc3Vm::REG[Register::R1] = UInt16::MAX }

    context "when the CPU adds the constant -1 to R1 and puts the result in R0 (ADD R0, R1, #-1)" do
      before_each { Lc3Vm.execute(InstructionHelper.add_imm(number(Register::R0), number(Register::R1), UInt16::MAX)) }

      it "then R0 holds -2" do
        Lc3Vm::REG[Register::R0].to_i16!.should eq(-2)
      end
    end

    context "when the CPU adds the constant 1 to R1 and puts the result in R0 (ADD R0, R1, #1)" do
      before_each { Lc3Vm.execute(InstructionHelper.add_imm(number(Register::R0), number(Register::R1), 1_u16)) }

      it "then R0 holds 0" do
        Lc3Vm::REG[Register::R0].should eq(0_u16)
      end
    end
  end

  context "given register R1 holds 2 and register R2 holds 1" do
    before_each do
      Lc3Vm::REG[Register::R1] = 2_u16
      Lc3Vm::REG[Register::R2] = 1_u16
    end

    context "when the CPU adds R1 and R2 and puts the result in R0 (ADD R0, R1, R2)" do
      before_each { Lc3Vm.execute(InstructionHelper.add_reg(number(Register::R0), number(Register::R1), number(Register::R2))) }

      it "then R0 holds 3" do
        Lc3Vm::REG[Register::R0].should eq(3_u16)
      end
    end
  end
end

describe "AND: keeps only the bits that are set in both numbers" do
  context "given register R1 holds 0, so none of its bits are set" do
    context "when the CPU ANDs R1 with the constant 1 and puts the result in R0 (AND R0, R1, #1)" do
      before_each { Lc3Vm.execute(InstructionHelper.and_imm(number(Register::R0), number(Register::R1), 1_u16)) }

      it "then R0 holds 0" do
        Lc3Vm::REG[Register::R0].should eq(0_u16)
      end
    end
  end

  context "given register R1 holds 2 (binary 10) and register R2 holds 1 (binary 01)" do
    before_each do
      Lc3Vm::REG[Register::R1] = 2_u16
      Lc3Vm::REG[Register::R2] = 1_u16
    end

    context "when the CPU ANDs R1 with R2 and puts the result in R0 (AND R0, R1, R2)" do
      before_each { Lc3Vm.execute(InstructionHelper.and_reg(number(Register::R0), number(Register::R1), number(Register::R2))) }

      it "then R0 holds 0" do
        Lc3Vm::REG[Register::R0].should eq(0_u16)
      end
    end
  end
end

describe "LD: loads a value from memory near the current instruction into a register" do
  context "given the program counter is at address 0 and the memory word at address 1 holds 10" do
    before_each { Lc3Vm::MEMORY[1_u16] = 10_u16 }

    context "when the CPU loads the word one step past the program counter into R0 (LD R0, #1)" do
      before_each { Lc3Vm.execute(InstructionHelper.load(number(Register::R0), 1_u16)) }

      it "then R0 holds 10, the value stored at address 1" do
        Lc3Vm::REG[Register::R0].should eq(10_u16)
      end
    end
  end
end

describe "LDI: follows a pointer stored in memory and loads the value it points to" do
  context "given the program counter is at address 0, address 1 holds the pointer 10, and address 10 holds 11" do
    before_each do
      Lc3Vm::MEMORY[1_u16] = 10_u16
      Lc3Vm::MEMORY[10_u16] = 11_u16
    end

    context "when the CPU reads the pointer one step past the program counter and loads what it points to into R0 (LDI R0, #1)" do
      before_each { Lc3Vm.execute(InstructionHelper.load_indirect(number(Register::R0), 1_u16)) }

      it "then R0 holds 11, the value at the address the pointer names" do
        Lc3Vm::REG[Register::R0].should eq(11_u16)
      end
    end
  end
end

describe "LDR: loads from memory at an address held in a base register plus an offset" do
  context "given base register R1 holds the address 10 and the memory word at address 11 holds 10" do
    before_each do
      Lc3Vm::REG[Register::R1] = 10_u16
      Lc3Vm::MEMORY[11_u16] = 10_u16
    end

    context "when the CPU loads the word at R1 + 1 into R0 (LDR R0, R1, #1)" do
      before_each { Lc3Vm.execute(InstructionHelper.load_from_register(number(Register::R0), number(Register::R1), 1_u16)) }

      it "then R0 holds 10, the value stored at address 11" do
        Lc3Vm::REG[Register::R0].should eq(10_u16)
      end
    end
  end
end

describe "LEA: puts an address near the current instruction into a register, without reading memory" do
  context "given the program counter is at 0x3000, where programs start" do
    before_each { Lc3Vm::REG[Register::RPC] = 0x3000_u16 }

    context "when the CPU computes the address one step past the program counter into R0 (LEA R0, #1)" do
      before_each { Lc3Vm.execute(InstructionHelper.load_effective_address(number(Register::R0), 1_u16)) }

      it "then R0 holds the address 0x3001" do
        Lc3Vm::REG[Register::R0].should eq(0x3001_u16)
      end
    end
  end
end

describe "NOT: flips every bit of a number" do
  context "given register R1 holds 0, so all 16 of its bits are off" do
    context "when the CPU flips the bits of R1 and puts the result in R0 (NOT R0, R1)" do
      before_each { Lc3Vm.execute(InstructionHelper.not(number(Register::R0), number(Register::R1))) }

      it "then R0 has all 16 bits on (0xFFFF)" do
        Lc3Vm::REG[Register::R0].should eq(UInt16::MAX)
      end
    end
  end
end

describe "ST: stores a register into memory near the current instruction" do
  context "given the program counter is at 0x3000 and register R1 holds 1" do
    before_each do
      Lc3Vm::REG[Register::RPC] = 0x3000_u16
      Lc3Vm::REG[Register::R1] = 1_u16
    end

    context "when the CPU stores R1 one step past the program counter (ST R1, #1)" do
      before_each { Lc3Vm.execute(InstructionHelper.store(number(Register::R1), 1_u16)) }

      it "then the memory word at 0x3001 holds 1" do
        Lc3Vm::MEMORY[0x3001_u16].should eq(1_u16)
      end
    end
  end
end

describe "STI: follows a pointer stored in memory and stores a register where it points" do
  context "given the program counter is at 0x3000, register R1 holds 1, and address 0x3001 holds the pointer 10" do
    before_each do
      Lc3Vm::REG[Register::RPC] = 0x3000_u16
      Lc3Vm::REG[Register::R1] = 1_u16
      Lc3Vm::MEMORY[0x3001_u16] = 10_u16
    end

    context "when the CPU reads the pointer one step past the program counter and stores R1 where it points (STI R1, #1)" do
      before_each { Lc3Vm.execute(InstructionHelper.store_indirect(number(Register::R1), 1_u16)) }

      it "then the memory word at address 10 holds 1" do
        Lc3Vm::MEMORY[10_u16].should eq(1_u16)
      end
    end
  end
end

describe "STR: stores a register into memory at an address held in a base register plus an offset" do
  context "given register R1 holds 1, base register R2 holds the address 0x2000, and address 0x2001 holds an old value 10" do
    before_each do
      Lc3Vm::REG[Register::R1] = 1_u16
      Lc3Vm::REG[Register::R2] = 0x2000_u16
      Lc3Vm::MEMORY[0x2001_u16] = 10_u16
    end

    context "when the CPU stores R1 at R2 + 1 (STR R1, R2, #1)" do
      before_each { Lc3Vm.execute(InstructionHelper.store_from_register(number(Register::R1), number(Register::R2), 1_u16)) }

      it "then the memory word at 0x2001 holds 1" do
        Lc3Vm::MEMORY[0x2001_u16].should eq(1_u16)
      end
    end
  end
end

describe "JMP: continues the program at an address held in a register" do
  context "given register R2 holds the address 0x2000" do
    before_each { Lc3Vm::REG[Register::R2] = 0x2000_u16 }

    context "when the CPU jumps to the address in R2 (JMP R2)" do
      before_each { Lc3Vm.execute(InstructionHelper.jump(number(Register::R2))) }

      it "then the program counter is 0x2000" do
        Lc3Vm::REG[Register::RPC].should eq(0x2000_u16)
      end
    end
  end
end

describe "JSR: calls a subroutine at an offset and remembers where to come back to" do
  context "given the program counter is at 0x0007" do
    before_each { Lc3Vm::REG[Register::RPC] = 0x0007_u16 }

    context "when the CPU calls the subroutine at offset 0x0600 (JSR #0x600)" do
      before_each { Lc3Vm.execute(InstructionHelper.jump_to_subroutine_offset(0x0600_u16)) }

      it "then the program counter is 0x0600, the start of the subroutine" do
        Lc3Vm::REG[Register::RPC].should eq(0x0600_u16)
      end

      it "then R7 holds 0x0007, the return address the subroutine goes back to" do
        Lc3Vm::REG[Register::R7].should eq(0x0007_u16)
      end
    end
  end
end

describe "JSRR: calls a subroutine at an address held in a register and remembers where to come back to" do
  context "given the program counter is at 0x0007 and register R1 holds the subroutine address 0x2000" do
    before_each do
      Lc3Vm::REG[Register::RPC] = 0x0007_u16
      Lc3Vm::REG[Register::R1] = 0x2000_u16
    end

    context "when the CPU calls the subroutine whose address is in R1 (JSRR R1)" do
      before_each { Lc3Vm.execute(InstructionHelper.jump_to_subroutine_direct(number(Register::R1))) }

      it "then the program counter is 0x2000, the start of the subroutine" do
        Lc3Vm::REG[Register::RPC].should eq(0x2000_u16)
      end

      it "then R7 holds 0x0007, the return address the subroutine goes back to" do
        Lc3Vm::REG[Register::R7].should eq(0x0007_u16)
      end
    end
  end
end

describe "BR: jumps only when the result of the last calculation matches the condition" do
  context "given the program counter is at 0x3000" do
    before_each { Lc3Vm::REG[Register::RPC] = 0x3000_u16 }

    context "and the condition flags match the condition the branch tests" do
      before_each { Lc3Vm::REG[Register::RCND] = 1_u16 }

      context "when the CPU branches with offset 1 (BR #1)" do
        before_each { Lc3Vm.execute(InstructionHelper.branch(1_u16, 1_u16)) }

        it "then the program counter moves to 0x0001" do
          Lc3Vm::REG[Register::RPC].should eq(0x0001_u16)
        end
      end
    end

    context "and the condition flags do not match the condition the branch tests" do
      context "when the CPU branches with offset 1 (BR #1)" do
        before_each { Lc3Vm.execute(InstructionHelper.branch(1_u16, 1_u16)) }

        it "then the program counter stays at 0x3000" do
          Lc3Vm::REG[Register::RPC].should eq(0x3000_u16)
        end
      end
    end
  end
end
