require "./spec_helper"

describe "Reading which register an instruction uses as its source or base address" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  [Register::R0, Register::R1, Register::R2, Register::R3,
   Register::R4, Register::R5, Register::R6, Register::R7].each do |register|
    context "given an instruction that names #{register} as its source register in bits 8 to 6" do
      context "when the CPU decodes which source register it names" do
        it "then it finds #{register}, not a different register" do
          machine.extract_src1(number(register) << 6).should eq(number(register))
        end
      end
    end
  end

  context "given register R5 holds 10, while R1, which shares its two low bits, holds 0" do
    before_each { machine.registers[Register::R5] = 10_u16 }

    context "when the CPU adds the constant 1 to R5 and puts the result in R0 (ADD R0, R5, #1)" do
      before_each { machine.execute(Instructions.add_imm(number(Register::R0), number(Register::R5), 1_u16)) }

      it "then R0 holds 11" do
        machine.registers[Register::R0].should eq(11_u16)
      end
    end
  end

  context "given register R4 holds 7, while R0, which shares its two low bits, holds 0" do
    before_each { machine.registers[Register::R4] = 7_u16 }

    context "when the CPU ANDs R4 with the constant 15 and puts the result in R0 (AND R0, R4, #15)" do
      before_each { machine.execute(Instructions.and_imm(number(Register::R0), number(Register::R4), 15_u16)) }

      it "then R0 holds 7" do
        machine.registers[Register::R0].should eq(7_u16)
      end
    end
  end

  context "given register R6 holds 0x00FF (low 8 bits on), while R2, which shares its two low bits, holds 0" do
    before_each { machine.registers[Register::R6] = 0x00FF_u16 }

    context "when the CPU flips the bits of R6 and puts the result in R0 (NOT R0, R6)" do
      before_each { machine.execute(Instructions.not(number(Register::R0), number(Register::R6))) }

      it "then R0 holds 0xFF00 (high 8 bits on)" do
        machine.registers[Register::R0].should eq(0xFF00_u16)
      end
    end
  end

  context "given base register R7 holds the address 0x4000 and the memory word at 0x4001 holds 42" do
    before_each do
      machine.registers[Register::R7] = 0x4000_u16
      machine.memory[0x4001_u16] = 42_u16
    end

    context "when the CPU loads the word at R7 + 1 into R0 (LDR R0, R7, #1)" do
      before_each { machine.execute(Instructions.load_from_register(number(Register::R0), number(Register::R7), 1_u16)) }

      it "then R0 holds 42" do
        machine.registers[Register::R0].should eq(42_u16)
      end
    end
  end

  context "given register R0 holds 42 and base register R4 holds the address 0x4000" do
    before_each do
      machine.registers[Register::R0] = 42_u16
      machine.registers[Register::R4] = 0x4000_u16
    end

    context "when the CPU stores R0 at R4 + 1 (STR R0, R4, #1)" do
      before_each { machine.execute(Instructions.store_from_register(number(Register::R0), number(Register::R4), 1_u16)) }

      it "then the memory word at 0x4001 holds 42" do
        machine.memory[0x4001_u16].should eq(42_u16)
      end
    end
  end

  context "given register R6 holds the address 0x4000" do
    before_each { machine.registers[Register::R6] = 0x4000_u16 }

    context "when the CPU jumps to the address in R6 (JMP R6)" do
      before_each { machine.execute(Instructions.jump(number(Register::R6))) }

      it "then the program counter is 0x4000" do
        machine.registers[Register::RPC].should eq(0x4000_u16)
      end
    end
  end

  context "given a subroutine was called and R7 holds its return address 0x3456" do
    before_each { machine.registers[Register::R7] = 0x3456_u16 }

    context "when the subroutine returns to its caller (RET, which is JMP R7)" do
      before_each { machine.execute(Instructions.jump(number(Register::R7))) }

      it "then the program counter is 0x3456" do
        machine.registers[Register::RPC].should eq(0x3456_u16)
      end
    end
  end

  context "given the program counter is at 0x3000 and register R5 holds the subroutine address 0x4000" do
    before_each do
      machine.registers[Register::RPC] = 0x3000_u16
      machine.registers[Register::R5] = 0x4000_u16
    end

    context "when the CPU calls the subroutine whose address is in R5 (JSRR R5)" do
      before_each { machine.execute(Instructions.jump_to_subroutine_direct(number(Register::R5))) }

      it "then the program counter is 0x4000" do
        machine.registers[Register::RPC].should eq(0x4000_u16)
      end
    end
  end
end
