require "./spec_helper"

private def step_word(machine : Lc3Vm::Machine, *, word : UInt16, at address : UInt16 = 0x3000_u16) : Nil
  machine.memory[address] = word
  machine.registers[Register::RPC] = address
  machine.step
end

describe "Illegal opcodes: RTI (0x8) and the reserved opcode (0xD) raise Lc3Vm::IllegalOpcode naming the opcode and the instruction's address" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  {
    0x8000_u16 => {opcode: 0x8_u16, label: "x8"},
    0xD000_u16 => {opcode: 0xD_u16, label: "xD"},
    0xDABC_u16 => {opcode: 0xD_u16, label: "xD"},
  }.each do |word, expected|
    context "given the word 0x#{word.to_s(16, upcase: true)} is stored at 0x3000" do
      it "then the error is a Lc3Vm::Error" do
        expect_raises(Lc3Vm::Error) { step_word(machine, word: word) }
      end

      it "then the error carries opcode #{expected[:label]}" do
        error = expect_raises(Lc3Vm::IllegalOpcode) { step_word(machine, word: word) }
        error.opcode.should eq(expected[:opcode])
      end

      it "then the error carries address 0x3000" do
        error = expect_raises(Lc3Vm::IllegalOpcode) { step_word(machine, word: word) }
        error.address.should eq(0x3000_u16)
      end

      it "then the message names #{expected[:label]} and x3000" do
        error = expect_raises(Lc3Vm::IllegalOpcode) { step_word(machine, word: word) }
        message = error.message.to_s
        message.should match(/\b#{expected[:label]}\b/)
        message.should contain("x3000")
      end
    end
  end

  {0x0042_u16 => "x0042", 0xFFFF_u16 => "xFFFF"}.each do |address, label|
    context "given the reserved opcode is stored at #{label}" do
      it "then the error carries that address and the message names #{label}" do
        error = expect_raises(Lc3Vm::IllegalOpcode) { step_word(machine, word: 0xD000_u16, at: address) }
        error.address.should eq(address)
        error.message.to_s.should contain(label)
      end
    end
  end
end

describe "Running a program that reaches an illegal opcode: the CPU stops there instead of skipping it" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given the reserved opcode at 0x3000, ADD R0, R0, #1 at 0x3001 and HALT (TRAP x25) at 0x3002" do
    before_each do
      machine.memory[0x3000] = 0xD000_u16
      machine.memory[0x3001] = Instructions.add_imm(number(Register::R0), number(Register::R0), 1_u16)
      machine.memory[0x3002] = Instructions.trap(0x25_u16)
    end

    it "then Lc3Vm::IllegalOpcode is raised and the ADD never runs" do
      expect_raises(Lc3Vm::IllegalOpcode) { machine.run }
      machine.registers[Register::R0].should eq(0_u16)
    end
  end
end
