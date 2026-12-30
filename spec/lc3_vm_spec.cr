require "./spec_helper"

describe "ADD: adds two numbers and puts the sum in a destination register" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given register R1 holds the number 0" do
    context "when the CPU adds the constant 1 to R1 and puts the result in R0 (ADD R0, R1, #1)" do
      before_each { machine.execute(Instructions.add_imm(number(Register::R0), number(Register::R1), 1_u16)) }

      it "then R0 holds 1" do
        machine.registers[Register::R0].should eq(1_u16)
      end
    end
  end

  context "given register R1 holds the number 1" do
    before_each { machine.registers[Register::R1] = 1_u16 }

    context "when the CPU adds the constant 1 to R1 and puts the result in R0 (ADD R0, R1, #1)" do
      before_each { machine.execute(Instructions.add_imm(number(Register::R0), number(Register::R1), 1_u16)) }

      it "then R0 holds 2" do
        machine.registers[Register::R0].should eq(2_u16)
      end
    end
  end

  context "given register R1 holds -1, stored as 0xFFFF in 16-bit two's complement" do
    before_each { machine.registers[Register::R1] = UInt16::MAX }

    context "when the CPU adds the constant -1 to R1 and puts the result in R0 (ADD R0, R1, #-1)" do
      before_each { machine.execute(Instructions.add_imm(number(Register::R0), number(Register::R1), UInt16::MAX)) }

      it "then R0 holds -2" do
        machine.registers[Register::R0].to_i16!.should eq(-2)
      end
    end

    context "when the CPU adds the constant 1 to R1 and puts the result in R0 (ADD R0, R1, #1)" do
      before_each { machine.execute(Instructions.add_imm(number(Register::R0), number(Register::R1), 1_u16)) }

      it "then R0 holds 0" do
        machine.registers[Register::R0].should eq(0_u16)
      end
    end
  end

  context "given register R1 holds 2 and register R2 holds 1" do
    before_each do
      machine.registers[Register::R1] = 2_u16
      machine.registers[Register::R2] = 1_u16
    end

    context "when the CPU adds R1 and R2 and puts the result in R0 (ADD R0, R1, R2)" do
      before_each { machine.execute(Instructions.add_reg(number(Register::R0), number(Register::R1), number(Register::R2))) }

      it "then R0 holds 3" do
        machine.registers[Register::R0].should eq(3_u16)
      end
    end
  end

  context "given register R1 holds -1 (0xFFFF) and register R2 holds 1" do
    before_each do
      machine.registers[Register::R1] = UInt16::MAX
      machine.registers[Register::R2] = 1_u16
    end

    context "when the CPU adds R1 and R2 and puts the result in R0 (ADD R0, R1, R2)" do
      before_each { machine.execute(Instructions.add_reg(number(Register::R0), number(Register::R1), number(Register::R2))) }

      it "then R0 wraps around to 0" do
        machine.registers[Register::R0].should eq(0_u16)
      end
    end
  end

  context "given registers R1 and R2 both hold -1 (0xFFFF)" do
    before_each do
      machine.registers[Register::R1] = UInt16::MAX
      machine.registers[Register::R2] = UInt16::MAX
    end

    context "when the CPU adds R1 and R2 and puts the result in R0 (ADD R0, R1, R2)" do
      before_each { machine.execute(Instructions.add_reg(number(Register::R0), number(Register::R1), number(Register::R2))) }

      it "then R0 holds -2" do
        machine.registers[Register::R0].to_i16!.should eq(-2)
      end
    end
  end
end

describe "AND: keeps only the bits that are set in both numbers" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given register R1 holds 0, so none of its bits are set" do
    context "when the CPU ANDs R1 with the constant 1 and puts the result in R0 (AND R0, R1, #1)" do
      before_each { machine.execute(Instructions.and_imm(number(Register::R0), number(Register::R1), 1_u16)) }

      it "then R0 holds 0" do
        machine.registers[Register::R0].should eq(0_u16)
      end
    end
  end

  context "given register R1 holds 2 (binary 10) and register R2 holds 1 (binary 01)" do
    before_each do
      machine.registers[Register::R1] = 2_u16
      machine.registers[Register::R2] = 1_u16
    end

    context "when the CPU ANDs R1 with R2 and puts the result in R0 (AND R0, R1, R2)" do
      before_each { machine.execute(Instructions.and_reg(number(Register::R0), number(Register::R1), number(Register::R2))) }

      it "then R0 holds 0" do
        machine.registers[Register::R0].should eq(0_u16)
      end
    end
  end
end

describe "LD: loads a value from memory near the current instruction into a register" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given the program counter is at address 0 and the memory word at address 1 holds 10" do
    before_each { machine.memory[1_u16] = 10_u16 }

    context "when the CPU loads the word one step past the program counter into R0 (LD R0, #1)" do
      before_each { machine.execute(Instructions.load(number(Register::R0), 1_u16)) }

      it "then R0 holds 10, the value stored at address 1" do
        machine.registers[Register::R0].should eq(10_u16)
      end
    end
  end

  context "given the program counter is at 0x3000" do
    before_each { machine.registers[Register::RPC] = 0x3000_u16 }

    context "when the CPU loads with the largest positive offset (LD R0, #255, offset 0x0FF)" do
      before_each do
        machine.memory[0x30FF_u16] = 7_u16
        machine.execute(Instructions.load(number(Register::R0), 0x00FF_u16))
      end

      it "then R0 holds 7, the value stored at 0x30FF" do
        machine.registers[Register::R0].should eq(7_u16)
      end
    end

    context "when the CPU loads with the most negative offset (LD R0, #-256, offset 0x100)" do
      before_each do
        machine.memory[0x2F00_u16] = 7_u16
        machine.execute(Instructions.load(number(Register::R0), 0xFF00_u16))
      end

      it "then R0 holds 7, the value stored at 0x2F00" do
        machine.registers[Register::R0].should eq(7_u16)
      end
    end
  end
end

describe "LDI: follows a pointer stored in memory and loads the value it points to" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given the program counter is at address 0, address 1 holds the pointer 10, and address 10 holds 11" do
    before_each do
      machine.memory[1_u16] = 10_u16
      machine.memory[10_u16] = 11_u16
    end

    context "when the CPU reads the pointer one step past the program counter and loads what it points to into R0 (LDI R0, #1)" do
      before_each { machine.execute(Instructions.load_indirect(number(Register::R0), 1_u16)) }

      it "then R0 holds 11, the value at the address the pointer names" do
        machine.registers[Register::R0].should eq(11_u16)
      end
    end
  end

  context "given the program counter is at 0x3000 and address 0x4000 holds 7" do
    before_each do
      machine.registers[Register::RPC] = 0x3000_u16
      machine.memory[0x4000_u16] = 7_u16
    end

    context "when the CPU reads the pointer at the largest positive offset (LDI R0, #255, offset 0x0FF)" do
      before_each do
        machine.memory[0x30FF_u16] = 0x4000_u16
        machine.execute(Instructions.load_indirect(number(Register::R0), 0x00FF_u16))
      end

      it "then R0 holds 7, the value at the address the pointer at 0x30FF names" do
        machine.registers[Register::R0].should eq(7_u16)
      end
    end

    context "when the CPU reads the pointer at the most negative offset (LDI R0, #-256, offset 0x100)" do
      before_each do
        machine.memory[0x2F00_u16] = 0x4000_u16
        machine.execute(Instructions.load_indirect(number(Register::R0), 0xFF00_u16))
      end

      it "then R0 holds 7, the value at the address the pointer at 0x2F00 names" do
        machine.registers[Register::R0].should eq(7_u16)
      end
    end
  end
end

describe "LDR: loads from memory at an address held in a base register plus an offset" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given base register R1 holds the address 10 and the memory word at address 11 holds 10" do
    before_each do
      machine.registers[Register::R1] = 10_u16
      machine.memory[11_u16] = 10_u16
    end

    context "when the CPU loads the word at R1 + 1 into R0 (LDR R0, R1, #1)" do
      before_each { machine.execute(Instructions.load_from_register(number(Register::R0), number(Register::R1), 1_u16)) }

      it "then R0 holds 10, the value stored at address 11" do
        machine.registers[Register::R0].should eq(10_u16)
      end
    end
  end

  context "given base register R1 holds the address 0x2000" do
    before_each { machine.registers[Register::R1] = 0x2000_u16 }

    context "when the CPU loads with the largest positive offset (LDR R0, R1, #31, offset 0x1F)" do
      before_each do
        machine.memory[0x201F_u16] = 7_u16
        machine.execute(Instructions.load_from_register(number(Register::R0), number(Register::R1), 0x001F_u16))
      end

      it "then R0 holds 7, the value stored at 0x201F" do
        machine.registers[Register::R0].should eq(7_u16)
      end
    end

    context "when the CPU loads with the most negative offset (LDR R0, R1, #-32, offset 0x20)" do
      before_each do
        machine.memory[0x1FE0_u16] = 7_u16
        machine.execute(Instructions.load_from_register(number(Register::R0), number(Register::R1), 0xFFE0_u16))
      end

      it "then R0 holds 7, the value stored at 0x1FE0" do
        machine.registers[Register::R0].should eq(7_u16)
      end
    end
  end
end

describe "LEA: puts an address near the current instruction into a register, without reading memory" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given the program counter is at 0x3000, where programs start" do
    before_each { machine.registers[Register::RPC] = 0x3000_u16 }

    context "when the CPU computes the address one step past the program counter into R0 (LEA R0, #1)" do
      before_each { machine.execute(Instructions.load_effective_address(number(Register::R0), 1_u16)) }

      it "then R0 holds the address 0x3001" do
        machine.registers[Register::R0].should eq(0x3001_u16)
      end
    end
  end
end

describe "NOT: flips every bit of a number" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given register R1 holds 0, so all 16 of its bits are off" do
    context "when the CPU flips the bits of R1 and puts the result in R0 (NOT R0, R1)" do
      before_each { machine.execute(Instructions.not(number(Register::R0), number(Register::R1))) }

      it "then R0 has all 16 bits on (0xFFFF)" do
        machine.registers[Register::R0].should eq(UInt16::MAX)
      end
    end
  end
end

describe "ST: stores a register into memory near the current instruction" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given the program counter is at 0x3000 and register R1 holds 1" do
    before_each do
      machine.registers[Register::RPC] = 0x3000_u16
      machine.registers[Register::R1] = 1_u16
    end

    context "when the CPU stores R1 one step past the program counter (ST R1, #1)" do
      before_each { machine.execute(Instructions.store(number(Register::R1), 1_u16)) }

      it "then the memory word at 0x3001 holds 1" do
        machine.memory[0x3001_u16].should eq(1_u16)
      end
    end

    context "when the CPU stores R1 one step before the program counter (ST R1, #-1, offset 0x1FF)" do
      before_each { machine.execute(Instructions.store(number(Register::R1), 0x01FF_u16)) }

      it "then the memory word at 0x2FFF holds 1" do
        machine.memory[0x2FFF_u16].should eq(1_u16)
      end
    end
  end
end

describe "STI: follows a pointer stored in memory and stores a register where it points" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given the program counter is at 0x3000, register R1 holds 1, and address 0x3001 holds the pointer 10" do
    before_each do
      machine.registers[Register::RPC] = 0x3000_u16
      machine.registers[Register::R1] = 1_u16
      machine.memory[0x3001_u16] = 10_u16
    end

    context "when the CPU reads the pointer one step past the program counter and stores R1 where it points (STI R1, #1)" do
      before_each { machine.execute(Instructions.store_indirect(number(Register::R1), 1_u16)) }

      it "then the memory word at address 10 holds 1" do
        machine.memory[10_u16].should eq(1_u16)
      end
    end
  end

  context "given the program counter is at 0x3000, register R1 holds 1, and address 0x2FFF holds the pointer 20" do
    before_each do
      machine.registers[Register::RPC] = 0x3000_u16
      machine.registers[Register::R1] = 1_u16
      machine.memory[0x2FFF_u16] = 20_u16
    end

    context "when the CPU reads the pointer one step before the program counter and stores R1 where it points (STI R1, #-1, offset 0x1FF)" do
      before_each { machine.execute(Instructions.store_indirect(number(Register::R1), 0x01FF_u16)) }

      it "then the memory word at address 20 holds 1" do
        machine.memory[20_u16].should eq(1_u16)
      end
    end
  end
end

describe "STR: stores a register into memory at an address held in a base register plus an offset" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given register R1 holds 1, base register R2 holds the address 0x2000, and address 0x2001 holds an old value 10" do
    before_each do
      machine.registers[Register::R1] = 1_u16
      machine.registers[Register::R2] = 0x2000_u16
      machine.memory[0x2001_u16] = 10_u16
    end

    context "when the CPU stores R1 at R2 + 1 (STR R1, R2, #1)" do
      before_each { machine.execute(Instructions.store_from_register(number(Register::R1), number(Register::R2), 1_u16)) }

      it "then the memory word at 0x2001 holds 1" do
        machine.memory[0x2001_u16].should eq(1_u16)
      end
    end

    context "when the CPU stores R1 at R2 - 1 (STR R1, R2, #-1, offset 0x3F)" do
      before_each { machine.execute(Instructions.store_from_register(number(Register::R1), number(Register::R2), 0x003F_u16)) }

      it "then the memory word at 0x1FFF holds 1" do
        machine.memory[0x1FFF_u16].should eq(1_u16)
      end
    end

    context "when the CPU stores R1 at R2 - 32, the most negative 6-bit offset (STR R1, R2, #-32, offset 0x20)" do
      before_each { machine.execute(Instructions.store_from_register(number(Register::R1), number(Register::R2), 0x0020_u16)) }

      it "then the memory word at 0x1FE0 holds 1" do
        machine.memory[0x1FE0_u16].should eq(1_u16)
      end
    end
  end
end

describe "JMP: continues the program at an address held in a register" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given register R2 holds the address 0x2000" do
    before_each { machine.registers[Register::R2] = 0x2000_u16 }

    context "when the CPU jumps to the address in R2 (JMP R2)" do
      before_each { machine.execute(Instructions.jump(number(Register::R2))) }

      it "then the program counter is 0x2000" do
        machine.registers[Register::RPC].should eq(0x2000_u16)
      end
    end
  end
end

describe "JSR: calls a subroutine at an offset and remembers where to come back to" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given the program counter is at 0x3000" do
    before_each { machine.registers[Register::RPC] = 0x3000_u16 }

    context "when the CPU calls the subroutine 0x200 words ahead (JSR #512)" do
      before_each { machine.execute(Instructions.jump_to_subroutine_offset(0x0200_u16)) }

      it "then the program counter is 0x3200, the start of the subroutine" do
        machine.registers[Register::RPC].should eq(0x3200_u16)
      end

      it "then R7 holds 0x3000, the return address the subroutine goes back to" do
        machine.registers[Register::R7].should eq(0x3000_u16)
      end
    end

    context "when the CPU calls the subroutine one word back (JSR #-1, offset 0x7FF)" do
      before_each { machine.execute(Instructions.jump_to_subroutine_offset(0x07FF_u16)) }

      it "then the program counter is 0x2FFF" do
        machine.registers[Register::RPC].should eq(0x2FFF_u16)
      end

      it "then R7 holds 0x3000, the return address the subroutine goes back to" do
        machine.registers[Register::R7].should eq(0x3000_u16)
      end
    end

    context "when the CPU calls the subroutine as far back as 11 bits reach (JSR #-1024, offset 0x400)" do
      before_each { machine.execute(Instructions.jump_to_subroutine_offset(0x0400_u16)) }

      it "then the program counter is 0x2C00" do
        machine.registers[Register::RPC].should eq(0x2C00_u16)
      end
    end
  end

  context "given the program counter is at 0x0000" do
    context "when the CPU calls the subroutine one word back (JSR #-1)" do
      before_each { machine.execute(Instructions.jump_to_subroutine_offset(0x07FF_u16)) }

      it "then the program counter wraps around to 0xFFFF instead of raising OverflowError" do
        machine.registers[Register::RPC].should eq(0xFFFF_u16)
      end
    end
  end
end

describe "JSRR: calls a subroutine at an address held in a register and remembers where to come back to" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given the program counter is at 0x0007 and register R1 holds the subroutine address 0x2000" do
    before_each do
      machine.registers[Register::RPC] = 0x0007_u16
      machine.registers[Register::R1] = 0x2000_u16
    end

    context "when the CPU calls the subroutine whose address is in R1 (JSRR R1)" do
      before_each { machine.execute(Instructions.jump_to_subroutine_direct(number(Register::R1))) }

      it "then the program counter is 0x2000, the start of the subroutine" do
        machine.registers[Register::RPC].should eq(0x2000_u16)
      end

      it "then R7 holds 0x0007, the return address the subroutine goes back to" do
        machine.registers[Register::R7].should eq(0x0007_u16)
      end
    end
  end
end

describe "BR: jumps only when the result of the last calculation matches the condition" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given the program counter is at 0x3000" do
    before_each { machine.registers[Register::RPC] = 0x3000_u16 }

    context "and the condition flags match the condition the branch tests" do
      before_each { machine.registers[Register::RCND] = 1_u16 }

      context "when the CPU branches with offset 1 (BR #1)" do
        before_each { machine.execute(Instructions.branch(1_u16, 1_u16)) }

        it "then the program counter moves one word ahead to 0x3001" do
          machine.registers[Register::RPC].should eq(0x3001_u16)
        end
      end

      context "when the CPU branches with the largest positive offset (BR #255, offset 0x0FF)" do
        before_each { machine.execute(Instructions.branch(1_u16, 0x00FF_u16)) }

        it "then the program counter moves to 0x30FF" do
          machine.registers[Register::RPC].should eq(0x30FF_u16)
        end
      end

      context "when the CPU branches one word back (BR #-1, offset 0x1FF)" do
        before_each { machine.execute(Instructions.branch(1_u16, 0x01FF_u16)) }

        it "then the program counter moves back to 0x2FFF" do
          machine.registers[Register::RPC].should eq(0x2FFF_u16)
        end
      end

      context "when the CPU branches with the most negative offset (BR #-256, offset 0x100)" do
        before_each { machine.execute(Instructions.branch(1_u16, 0x0100_u16)) }

        it "then the program counter moves back to 0x2F00" do
          machine.registers[Register::RPC].should eq(0x2F00_u16)
        end
      end
    end

    context "and the condition flags do not match the condition the branch tests" do
      context "when the CPU branches with offset 1 (BR #1)" do
        before_each { machine.execute(Instructions.branch(1_u16, 1_u16)) }

        it "then the program counter stays at 0x3000" do
          machine.registers[Register::RPC].should eq(0x3000_u16)
        end
      end
    end
  end

  context "given the program counter is at 0xFFFF, the last address, and the condition flags match" do
    before_each do
      machine.registers[Register::RPC] = 0xFFFF_u16
      machine.registers[Register::RCND] = 1_u16
    end

    context "when the CPU branches one word ahead (BR #1)" do
      before_each { machine.execute(Instructions.branch(1_u16, 1_u16)) }

      it "then the program counter wraps around to 0x0000 instead of raising OverflowError" do
        machine.registers[Register::RPC].should eq(0x0000_u16)
      end
    end
  end
end
