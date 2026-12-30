require "./spec_helper"

describe "Loading a program image: copies a program's 16-bit words into memory, starting where programs run from (0x3000)" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given a program of two words, 0x1234 and 0xABCD" do
    context "when the VM loads it" do
      before_each { machine.load_image(image([0x1234_u16, 0xABCD_u16])) }

      it "then the first word is at 0x3000, the program start address" do
        machine.memory[Lc3Vm::Machine::PC_START].should eq(0x1234_u16)
      end

      it "then the second word is at the next address, 0x3001" do
        machine.memory[Lc3Vm::Machine::PC_START + 1].should eq(0xABCD_u16)
      end
    end
  end

  context "given a program whose middle word is 0, as data often is" do
    context "when the VM loads it" do
      before_each { machine.load_image(image([0x1111_u16, 0_u16, 0x2222_u16])) }

      it "then the 0 is stored at 0x3001 like any other word" do
        machine.memory[Lc3Vm::Machine::PC_START + 1].should eq(0_u16)
      end

      it "then the word after the 0 is loaded at 0x3002" do
        machine.memory[Lc3Vm::Machine::PC_START + 2].should eq(0x2222_u16)
      end
    end
  end

  context "given a program of a single word" do
    context "when the VM loads it" do
      before_each { machine.load_image(image([0x1111_u16])) }

      it "then memory after the program stays empty" do
        machine.memory[Lc3Vm::Machine::PC_START + 1].should eq(0_u16)
      end
    end
  end
end
