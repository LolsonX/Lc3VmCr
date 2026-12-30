require "./spec_helper"

describe "Condition flags: after writing a register, the CPU records whether the result is negative, zero or positive" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  {
    {0x0000_u16, Lc3Vm::Flags::FZ, "0, which is zero"},
    {0x0001_u16, Lc3Vm::Flags::FP, "1, the smallest positive number"},
    {0x7FFF_u16, Lc3Vm::Flags::FP, "0x7FFF, the largest positive number in 16-bit two's complement"},
    {0x8000_u16, Lc3Vm::Flags::FN, "0x8000, the most negative number in 16-bit two's complement"},
    {0xFFFF_u16, Lc3Vm::Flags::FN, "0xFFFF, which is -1 in 16-bit two's complement"},
  }.each do |value, flag, description|
    context "given register R1 holds #{description}" do
      before_each { machine.registers[Register::R1] = value }

      context "when the CPU copies R1 into R0 by adding the constant 0 (ADD R0, R1, #0)" do
        before_each { machine.execute(Instructions.add_imm(number(Register::R0), number(Register::R1), 0_u16)) }

        it "then the condition register holds only the #{flag} flag" do
          machine.registers[Register::RCND].should eq(flag.value)
        end
      end
    end
  end
end

describe "Condition flags: NOT records whether the flipped result is negative, zero or positive" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  {
    {0xFFFF_u16, Lc3Vm::Flags::FZ, "0xFFFF, so the flipped result is 0"},
    {0xFFFE_u16, Lc3Vm::Flags::FP, "0xFFFE, so the flipped result is 1"},
    {0x8000_u16, Lc3Vm::Flags::FP, "0x8000, so the flipped result is 0x7FFF, the largest positive number"},
    {0x7FFF_u16, Lc3Vm::Flags::FN, "0x7FFF, so the flipped result is 0x8000, the most negative number"},
    {0x0000_u16, Lc3Vm::Flags::FN, "0, so the flipped result is 0xFFFF, which is -1"},
  }.each do |value, flag, description|
    context "given register R1 holds #{description}" do
      before_each { machine.registers[Register::R1] = value }

      context "when the CPU flips the bits of R1 and puts the result in R0 (NOT R0, R1)" do
        before_each { machine.execute(Instructions.not(number(Register::R0), number(Register::R1))) }

        it "then the condition register holds only the #{flag} flag" do
          machine.registers[Register::RCND].should eq(flag.value)
        end
      end
    end
  end

  context "given an earlier instruction left the N flag set and register R1 holds 0xFFFF" do
    before_each do
      machine.registers[Register::RCND] = Lc3Vm::Flags::FN.value
      machine.registers[Register::R1] = 0xFFFF_u16
    end

    context "when the CPU flips the bits of R1 and puts the result in R0 (NOT R0, R1)" do
      before_each { machine.execute(Instructions.not(number(Register::R0), number(Register::R1))) }

      it "then the N flag is replaced by the Z flag" do
        machine.registers[Register::RCND].should eq(Lc3Vm::Flags::FZ.value)
      end
    end
  end
end

describe "Condition flags: after a reset the CPU starts with exactly one flag set" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "when the VM is reset" do
    it "then the condition register holds only the FZ flag" do
      machine.registers[Register::RCND].should eq(Lc3Vm::Flags::FZ.value)
    end
  end

  context "when the first instruction after a reset is an unconditional branch one step forward (BRnzp #1)" do
    before_each do
      machine.registers[Register::RPC] = 0x3000_u16
      machine.execute(Instructions.branch(0b111_u16, 1_u16))
    end

    it "then the program counter moves to 0x3001" do
      machine.registers[Register::RPC].should eq(0x3001_u16)
    end
  end
end
