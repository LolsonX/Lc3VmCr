require "./spec_helper"

def step_word(word : UInt16, at address : UInt16 = 0x3000_u16) : Nil
  Lc3Vm::MEMORY[address] = word
  Lc3Vm::REG[Register::RPC] = address
  Lc3Vm.step
end

describe "Illegal opcodes: RTI (0x8) and the reserved opcode (0xD) raise Lc3Vm::IllegalOpcode naming the opcode and the instruction's address" do
  {
    0x8000_u16 => {opcode: 0x8_u16, label: "x8"},
    0xD000_u16 => {opcode: 0xD_u16, label: "xD"},
    0xDABC_u16 => {opcode: 0xD_u16, label: "xD"},
  }.each do |word, expected|
    context "given the word 0x#{word.to_s(16, upcase: true)} is stored at 0x3000" do
      it "then the error is a Lc3Vm::Error" do
        expect_raises(Lc3Vm::Error) { step_word(word) }
      end

      it "then the error carries opcode #{expected[:label]}" do
        error = expect_raises(Lc3Vm::IllegalOpcode) { step_word(word) }
        error.opcode.should eq(expected[:opcode])
      end

      it "then the error carries address 0x3000" do
        error = expect_raises(Lc3Vm::IllegalOpcode) { step_word(word) }
        error.address.should eq(0x3000_u16)
      end

      it "then the message names #{expected[:label]} and x3000" do
        error = expect_raises(Lc3Vm::IllegalOpcode) { step_word(word) }
        message = error.message.to_s
        message.should match(/\b#{expected[:label]}\b/)
        message.should contain("x3000")
      end
    end
  end

  {0x0042_u16 => "x0042", 0xFFFF_u16 => "xFFFF"}.each do |address, label|
    context "given the reserved opcode is stored at #{label}" do
      it "then the error carries that address and the message names #{label}" do
        error = expect_raises(Lc3Vm::IllegalOpcode) { step_word(0xD000_u16, at: address) }
        error.address.should eq(address)
        error.message.to_s.should contain(label)
      end
    end
  end
end

describe "Running a program that reaches an illegal opcode: the CPU stops there instead of skipping it" do
  context "given the reserved opcode at 0x3000, ADD R0, R0, #1 at 0x3001 and HALT (TRAP x25) at 0x3002" do
    before_each do
      Lc3Vm::MEMORY[0x3000] = 0xD000_u16
      Lc3Vm::MEMORY[0x3001] = Instructions.add_imm(number(Register::R0), number(Register::R0), 1_u16)
      Lc3Vm::MEMORY[0x3002] = Instructions.trap(0x25_u16)
    end

    it "then Lc3Vm::IllegalOpcode is raised and the ADD never runs" do
      expect_raises(Lc3Vm::IllegalOpcode) { Lc3Vm.start }
      Lc3Vm::REG[Register::R0].should eq(0_u16)
    end
  end
end
