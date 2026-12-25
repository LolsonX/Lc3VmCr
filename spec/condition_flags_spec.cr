require "./spec_helper"

describe "Condition flags: after writing a register, the CPU records whether the result is negative, zero or positive" do
  {
    {0x0000_u16, Lc3Vm::Flags::FZ, "0, which is zero"},
    {0x0001_u16, Lc3Vm::Flags::FP, "1, the smallest positive number"},
    {0x7FFF_u16, Lc3Vm::Flags::FP, "0x7FFF, the largest positive number in 16-bit two's complement"},
    {0x8000_u16, Lc3Vm::Flags::FN, "0x8000, the most negative number in 16-bit two's complement"},
    {0xFFFF_u16, Lc3Vm::Flags::FN, "0xFFFF, which is -1 in 16-bit two's complement"},
  }.each do |value, flag, description|
    context "given register R1 holds #{description}" do
      before_each { Lc3Vm::REG[Register::R1] = value }

      context "when the CPU copies R1 into R0 by adding the constant 0 (ADD R0, R1, #0)" do
        before_each { Lc3Vm.execute(InstructionHelper.add_imm(number(Register::R0), number(Register::R1), 0_u16)) }

        it "then the condition register holds only the #{flag} flag" do
          Lc3Vm::REG[Register::RCND].should eq(flag.value)
        end
      end
    end
  end
end
