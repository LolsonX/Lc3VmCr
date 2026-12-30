require "./spec_helper"

private def run_trap(machine : Lc3Vm::Machine, *, vector : UInt16, at address : UInt16 = 0x3000_u16) : String
  machine.memory[address] = Instructions.trap(vector)
  machine.registers[Register::RPC] = address
  machine.step
  machine.output.to_s
end

private def store_words(machine : Lc3Vm::Machine, *, at address : UInt16, words : Array(UInt16)) : Nil
  words.each_with_index { |word, i| machine.memory[address + i] = word }
end

describe "Console traps: output reaches the terminal as characters, without waiting for a buffer flush" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given R0 holds 0x0041, the code of 'A'" do
    before_each { machine.registers[Register::R0] = 0x0041_u16 }

    it "when OUT (TRAP x21) runs, then 'A' is printed" do
      run_trap(machine, vector: 0x21_u16).should eq("A")
    end
  end

  context "given the output is a buffered pipe and R0 holds 0x0041" do
    it "when OUT (TRAP x21) runs, then 'A' can be read from the pipe without anyone flushing it" do
      reader, writer = IO.pipe
      reader.read_timeout = 0.2.seconds
      writer.sync = false
      machine = Factory.machine(output: writer)
      machine.registers[Register::R0] = 0x0041_u16
      machine.memory[0x3000] = Instructions.trap(0x21_u16)
      machine.registers[Register::RPC] = 0x3000_u16

      machine.step

      buffer = Bytes.new(16)
      String.new(buffer[0, reader.read(buffer)]).should eq("A")
    end
  end

  context "given R0 holds 0x0141, with 'A' in the low byte and junk in the high byte" do
    before_each { machine.registers[Register::R0] = 0x0141_u16 }

    it "when OUT (TRAP x21) runs, then only the low byte is printed, as 'A'" do
      run_trap(machine, vector: 0x21_u16).should eq("A")
    end
  end

  context "given \"Hi!\" is stored one character per word at 0x4000, ended by a zero word, and R0 points at it" do
    before_each do
      store_words(machine, at: 0x4000_u16, words: ['H'.ord.to_u16, 'i'.ord.to_u16, '!'.ord.to_u16, 0_u16])
      machine.registers[Register::R0] = 0x4000_u16
    end

    it "when PUTS (TRAP x22) runs, then \"Hi!\" is printed" do
      run_trap(machine, vector: 0x22_u16).should eq("Hi!")
    end
  end

  context "given \"Hey\" is packed two characters per word at 0x4000, low byte first, and R0 points at it" do
    before_each do
      store_words(machine, at: 0x4000_u16, words: [0x6548_u16, 0x0079_u16, 0_u16])
      machine.registers[Register::R0] = 0x4000_u16
    end

    it "when PUTSP (TRAP x24) runs, then \"Hey\" is printed" do
      run_trap(machine, vector: 0x24_u16).should eq("Hey")
    end
  end

  context "given \"Hi\" is packed into one word at 0x4000, followed by a zero word, and R0 points at it" do
    before_each do
      store_words(machine, at: 0x4000_u16, words: [0x6948_u16, 0_u16])
      machine.registers[Register::R0] = 0x4000_u16
    end

    it "when PUTSP (TRAP x24) runs, then \"Hi\" is printed" do
      run_trap(machine, vector: 0x24_u16).should eq("Hi")
    end
  end

  context "given the user types 'A'" do
    it "when IN (TRAP x23) runs, then 'A' is echoed" do
      machine = Factory.machine(input: "A")
      output = run_trap(machine, vector: 0x23_u16)
      output.should end_with("A")
    end

    it "when IN (TRAP x23) runs, then R0 holds 0x0041" do
      machine = Factory.machine(input: "A")
      run_trap(machine, vector: 0x23_u16)
      machine.registers[Register::R0].should eq(0x0041_u16)
    end
  end
end

describe "GETW (TRAP x26): reads one line holding a decimal number into R0, the text PUTW (TRAP x27) prints" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  {
    "12\n"     => 12_u16,
    "0\n"      => 0_u16,
    "65535\n"  => 0xFFFF_u16,
    "-1\n"     => 0xFFFF_u16,
    "-32768\n" => 0x8000_u16,
    "  42 \n"  => 42_u16,
    "12"       => 12_u16,
  }.each do |input, expected|
    context "given the input holds #{input.inspect}" do
      it "then R0 holds 0x#{expected.to_s(16).rjust(4, '0').upcase}" do
        machine = Factory.machine(input: input)
        run_trap(machine, vector: 0x26_u16)
        machine.registers[Register::R0].should eq(expected)
      end
    end
  end

  context "given the input holds \"12\\n\"" do
    it "then nothing is printed" do
      machine = Factory.machine(input: "12\n")
      run_trap(machine, vector: 0x26_u16).should eq("")
    end
  end

  context "given the input holds \"3\\n4\\n\" and GETW runs twice" do
    it "then the first GETW reads 3 and the second reads 4" do
      machine = Factory.machine(input: "3\n4\n")
      run_trap(machine, vector: 0x26_u16)
      first = machine.registers[Register::R0]
      run_trap(machine, vector: 0x26_u16)

      {first, machine.registers[Register::R0]}.should eq({3_u16, 4_u16})
    end
  end

  {"\n", "abc\n", "12abc\n", "1 2\n", "65536\n", "-32769\n"}.each do |input|
    context "given the input holds #{input.inspect}" do
      it "then Lc3Vm::InputReadError is raised" do
        expect_raises(Lc3Vm::InputReadError) do
          machine = Factory.machine(input: input)
          run_trap(machine, vector: 0x26_u16)
        end
      end
    end
  end

  context "given the input is already at its end" do
    it "then Lc3Vm::InputReadError is raised" do
      expect_raises(Lc3Vm::InputReadError) do
        machine = Factory.machine(input: "")
        run_trap(machine, vector: 0x26_u16)
      end
    end
  end
end

describe "GETC (TRAP x20): reads one character into R0 without echoing it" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given the input holds 'A'" do
    it "then R0 holds 0x0041" do
      machine = Factory.machine(input: "A")
      run_trap(machine, vector: 0x20_u16)
      machine.registers[Register::R0].should eq(0x0041_u16)
    end

    it "then nothing is printed" do
      machine = Factory.machine(input: "A")
      run_trap(machine, vector: 0x20_u16).should eq("")
    end
  end

  context "given the input is already at its end" do
    before_each { machine.registers[Register::R0] = 0xBEEF_u16 }

    it "then R0 holds 0" do
      machine = Factory.machine(input: "")
      run_trap(machine, vector: 0x20_u16)
      machine.registers[Register::R0].should eq(0_u16)
    end
  end
end

describe "TRAP: saves the return address in R7 before running the service routine" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given OUT (TRAP x21) at 0x3000 and R7 holds 0xBEEF" do
    before_each do
      machine.registers[Register::R0] = 0x0041_u16
      machine.registers[Register::R7] = 0xBEEF_u16
    end

    it "then R7 holds 0x3001, the address of the next instruction" do
      run_trap(machine, vector: 0x21_u16)
      machine.registers[Register::R7].should eq(0x3001_u16)
    end
  end
end

describe "TRAP with a vector that has no service routine: raises Lc3Vm::UnknownTrap naming the vector and the TRAP's address" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  {0x00_u16 => "x00", 0x05_u16 => "x05", 0x1F_u16 => "x1F", 0x28_u16 => "x28", 0xFF_u16 => "xFF"}.each do |vector, label|
    context "given TRAP #{label} at 0x3000" do
      it "then Lc3Vm::UnknownTrap is raised" do
        expect_raises(Lc3Vm::UnknownTrap) { run_trap(machine, vector: vector) }
      end

      it "then the message names #{label} and x3000" do
        error = expect_raises(Lc3Vm::UnknownTrap) { run_trap(machine, vector: vector) }
        message = error.message.to_s
        message.should contain(label)
        message.should contain("x3000")
      end
    end
  end
end

describe "Lc3Vm::UnknownTrap: carries the TRAP's own address and writes it in the message as four hex digits" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  {0x0042_u16 => "x0042", 0xFFFF_u16 => "xFFFF"}.each do |address, label|
    context "given TRAP xFF at #{label}" do
      it "then the message names #{label}" do
        error = expect_raises(Lc3Vm::UnknownTrap) { run_trap(machine, vector: 0xFF_u16, at: address) }
        error.message.to_s.should contain(label)
      end

      it "then the error carries address #{label}" do
        error = expect_raises(Lc3Vm::UnknownTrap) { run_trap(machine, vector: 0xFF_u16, at: address) }
        error.address.should eq(address)
      end
    end
  end
end
