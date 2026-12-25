require "./spec_helper"

describe Lc3Vm do
  describe "load_image" do
    context "when given an IO" do
      it "writes words into memory starting at PC_START" do
        reset
        Lc3Vm.load_image(image([0x1234_u16, 0xABCD_u16]))

        Lc3Vm::MEMORY[Lc3Vm::PC_START].should eq(0x1234_u16)
        Lc3Vm::MEMORY[Lc3Vm::PC_START + 1].should eq(0xABCD_u16)
        reset
      end

      it "loads zero words as data" do
        reset
        Lc3Vm.load_image(image([0x1111_u16, 0_u16, 0x2222_u16]))

        Lc3Vm::MEMORY[Lc3Vm::PC_START + 1].should eq(0_u16)
        Lc3Vm::MEMORY[Lc3Vm::PC_START + 2].should eq(0x2222_u16)
        reset
      end

      it "stops at the end of the stream" do
        reset
        Lc3Vm.load_image(image([0x1111_u16]))

        Lc3Vm::MEMORY[Lc3Vm::PC_START + 1].should eq(0_u16)
        reset
      end
    end
  end
end
