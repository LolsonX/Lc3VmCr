require "./spec_helper"

describe "Memory: one 16-bit word for every address from 0x0000 to 0xFFFF" do
  context "given a fresh memory" do
    memory = Lc3Vm::Memory.new

    it "then it holds 65536 words, one per 16-bit address" do
      memory.memory.size.should eq(65536)
    end

    context "when the CPU writes 0x1234 to 0xFFFF, the last address" do
      before_each { memory[0xFFFF] = 0x1234_u16 }

      it "then reading 0xFFFF gives 0x1234 back" do
        memory[0xFFFF].should eq(0x1234_u16)
      end
    end
  end

  context "given memory that has been cleared" do
    memory = Lc3Vm::Memory.new.tap(&.clear)

    it "then it still holds 65536 words" do
      memory.memory.size.should eq(65536)
    end
  end
end
