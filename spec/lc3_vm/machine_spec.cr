require "../spec_helper"

describe Lc3Vm::Machine do
  context "given a new machine" do
    it "then the condition register holds the zero flag" do
      Factory.machine.registers[Register::RCND].should eq(Lc3Vm::Flags::FZ.value.to_u16)
    end
  end

  context "given two machines" do
    it "when one writes memory at 0x3000, then the other still reads 0" do
      first = Factory.machine
      second = Factory.machine

      first.memory[0x3000] = 0x1234_u16

      second.memory[0x3000].should eq(0_u16)
    end

    it "when one writes R0, then the other still reads 0" do
      first = Factory.machine
      second = Factory.machine

      first.registers[Register::R0] = 7_u16

      second.registers[Register::R0].should eq(0_u16)
    end
  end

  describe "#step" do
    context "given ADD R0, R1, #1 at 0x3000, R1 holding 4 and the program counter at 0x3000" do
      it "then R0 holds 5 and the program counter points at 0x3001" do
        machine = Factory.machine
        machine.memory[0x3000] = Instructions.add_imm(number(Register::R0), number(Register::R1), 1_u16)
        machine.registers[Register::R1] = 4_u16
        machine.registers[Register::RPC] = 0x3000_u16

        machine.step

        machine.registers[Register::R0].should eq(5_u16)
        machine.registers[Register::RPC].should eq(0x3001_u16)
      end
    end

    context "given ADD R0, R1, #-1 at 0x3000 and R1 holding 0" do
      it "then R0 holds 0xFFFF and the condition register holds the negative flag" do
        machine = Factory.machine
        machine.memory[0x3000] = Instructions.add_imm(number(Register::R0), number(Register::R1), 0x1F_u16)
        machine.registers[Register::RPC] = 0x3000_u16

        machine.step

        machine.registers[Register::R0].should eq(0xFFFF_u16)
        machine.registers[Register::RCND].should eq(Lc3Vm::Flags::FN.value.to_u16)
      end
    end

    context "given LD R1, #1 at 0x3000 and 0x3002 holding 0x00AB" do
      it "then R1 holds 0x00AB read from the machine's own memory" do
        machine = Factory.machine
        machine.memory[0x3000] = Instructions.load(number(Register::R1), 1_u16)
        machine.memory[0x3002] = 0x00AB_u16
        machine.registers[Register::RPC] = 0x3000_u16

        machine.step

        machine.registers[Register::R1].should eq(0x00AB_u16)
      end
    end

    context "given ST R0, #2 at 0x3000 and R0 holding 0x0042" do
      it "then the machine's memory at 0x3003 holds 0x0042" do
        machine = Factory.machine
        machine.memory[0x3000] = Instructions.store(number(Register::R0), 2_u16)
        machine.registers[Register::R0] = 0x0042_u16
        machine.registers[Register::RPC] = 0x3000_u16

        machine.step

        machine.memory[0x3003].should eq(0x0042_u16)
      end
    end

    context "given BRz #5 at 0x3000 on a new machine" do
      it "then the branch is taken, because a new machine starts with the zero flag, to 0x3006" do
        machine = Factory.machine
        machine.memory[0x3000] = Instructions.branch(Lc3Vm::Flags::FZ.value.to_u16, 5_u16)
        machine.registers[Register::RPC] = 0x3000_u16

        machine.step

        machine.registers[Register::RPC].should eq(0x3006_u16)
      end
    end

    context "given two machines with different programs at 0x3000" do
      it "when each takes one step, then each runs only its own program" do
        first = Factory.machine
        second = Factory.machine
        first.memory[0x3000] = Instructions.add_imm(number(Register::R0), number(Register::R0), 1_u16)
        second.memory[0x3000] = Instructions.add_imm(number(Register::R0), number(Register::R0), 2_u16)
        first.registers[Register::RPC] = 0x3000_u16
        second.registers[Register::RPC] = 0x3000_u16

        first.step
        second.step

        first.registers[Register::R0].should eq(1_u16)
        second.registers[Register::R0].should eq(2_u16)
      end
    end

    context "given AND R0, R1, #6 at 0x3000 and R1 holding 0b1100" do
      it "then R0 holds 0b0100 and the condition register holds the positive flag" do
        machine = machine_running(Instructions.and_imm(number(Register::R0), number(Register::R1), 0b0110_u16))
        machine.registers[Register::R1] = 0b1100_u16

        machine.step

        machine.registers[Register::R0].should eq(0b0100_u16)
        machine.registers[Register::RCND].should eq(Lc3Vm::Flags::FP.value.to_u16)
      end
    end

    context "given AND R0, R1, R2 at 0x3000, R1 holding 0x00F0 and R2 holding 0x000F" do
      it "then R0 holds 0 and the condition register holds the zero flag" do
        word = Instructions.and_reg(number(Register::R0), number(Register::R1), number(Register::R2))
        machine = machine_running(word)
        machine.registers[Register::R1] = 0x00F0_u16
        machine.registers[Register::R2] = 0x000F_u16
        machine.registers[Register::RCND] = Lc3Vm::Flags::FP.value.to_u16

        machine.step

        machine.registers[Register::R0].should eq(0_u16)
        machine.registers[Register::RCND].should eq(Lc3Vm::Flags::FZ.value.to_u16)
      end
    end

    context "given NOT R0, R1 at 0x3000 and R1 holding 0x00FF" do
      it "then R0 holds 0xFF00 and the condition register holds the negative flag" do
        machine = machine_running(Instructions.not(number(Register::R0), number(Register::R1)))
        machine.registers[Register::R1] = 0x00FF_u16

        machine.step

        machine.registers[Register::R0].should eq(0xFF00_u16)
        machine.registers[Register::RCND].should eq(Lc3Vm::Flags::FN.value.to_u16)
      end
    end

    context "given LDI R0, #1 at 0x3000, 0x3002 holding the pointer 0x4000 and 0x4000 holding 0x0055" do
      it "then R0 holds 0x0055" do
        machine = machine_running(Instructions.load_indirect(number(Register::R0), 1_u16))
        machine.memory[0x3002] = 0x4000_u16
        machine.memory[0x4000] = 0x0055_u16

        machine.step

        machine.registers[Register::R0].should eq(0x0055_u16)
      end
    end

    context "given STI R0, #1 at 0x3000, 0x3002 holding the pointer 0x4000 and R0 holding 0x0066" do
      it "then the machine's memory at 0x4000 holds 0x0066" do
        machine = machine_running(Instructions.store_indirect(number(Register::R0), 1_u16))
        machine.memory[0x3002] = 0x4000_u16
        machine.registers[Register::R0] = 0x0066_u16

        machine.step

        machine.memory[0x4000].should eq(0x0066_u16)
      end
    end

    context "given LDR R0, R1, #2 at 0x3000, R1 holding 0x4000 and 0x4002 holding 0x0077" do
      it "then R0 holds 0x0077" do
        machine = machine_running(Instructions.load_from_register(number(Register::R0), number(Register::R1), 2_u16))
        machine.registers[Register::R1] = 0x4000_u16
        machine.memory[0x4002] = 0x0077_u16

        machine.step

        machine.registers[Register::R0].should eq(0x0077_u16)
      end
    end

    context "given STR R0, R1, #-1 at 0x3000, R1 holding 0x4000 and R0 holding 0x0088" do
      it "then the machine's memory at 0x3FFF holds 0x0088" do
        word = Instructions.store_from_register(number(Register::R0), number(Register::R1), 0x3F_u16)
        machine = machine_running(word)
        machine.registers[Register::R1] = 0x4000_u16
        machine.registers[Register::R0] = 0x0088_u16

        machine.step

        machine.memory[0x3FFF].should eq(0x0088_u16)
      end
    end

    context "given JMP R2 at 0x3000 and R2 holding 0x5000" do
      it "then the program counter is 0x5000" do
        machine = machine_running(Instructions.jump(number(Register::R2)))
        machine.registers[Register::R2] = 0x5000_u16

        machine.step

        machine.registers[Register::RPC].should eq(0x5000_u16)
      end
    end

    context "given JSR #16 at 0x3000" do
      it "then R7 holds the return address 0x3001 and the program counter is 0x3011" do
        machine = machine_running(Instructions.jump_to_subroutine_offset(16_u16))

        machine.step

        machine.registers[Register::R7].should eq(0x3001_u16)
        machine.registers[Register::RPC].should eq(0x3011_u16)
      end
    end

    context "given JSRR R3 at 0x3000 and R3 holding 0x6000" do
      it "then R7 holds the return address 0x3001 and the program counter is 0x6000" do
        machine = machine_running(Instructions.jump_to_subroutine_direct(number(Register::R3)))
        machine.registers[Register::R3] = 0x6000_u16

        machine.step

        machine.registers[Register::R7].should eq(0x3001_u16)
        machine.registers[Register::RPC].should eq(0x6000_u16)
      end
    end

    context "given LEA R0, #2 at 0x3000 on a new machine" do
      it "then R0 holds 0x3003, and the flags follow the revision: positive in the original, unchanged zero in 2019" do
        machine = machine_running(Instructions.load_effective_address(number(Register::R0), 2_u16))

        machine.step

        expected_flag = machine.revision.original? ? Lc3Vm::Flags::FP : Lc3Vm::Flags::FZ
        machine.registers[Register::R0].should eq(0x3003_u16)
        machine.registers[Register::RCND].should eq(expected_flag.value.to_u16)
      end
    end

    context "given RTI (0x8000) at 0x3000" do
      it "then the step raises IllegalOpcode naming opcode 0x8 at address 0x3000" do
        machine = machine_running(0x8000_u16)

        error = expect_raises(Lc3Vm::IllegalOpcode) { machine.step }

        error.opcode.should eq(0x8_u16)
        error.address.should eq(0x3000_u16)
      end
    end

    context "given the reserved opcode (0xD000) at 0x3000" do
      it "then the step raises IllegalOpcode naming opcode 0xD at address 0x3000" do
        machine = machine_running(0xD000_u16)

        error = expect_raises(Lc3Vm::IllegalOpcode) { machine.step }

        error.opcode.should eq(0xD_u16)
        error.address.should eq(0x3000_u16)
      end
    end

    context "given TRAP x10, a vector with no service routine, at 0x3000" do
      it "then the step raises UnknownTrap naming vector 0x10 at 0x3000, with R7 already saved" do
        machine = machine_running(Instructions.trap(0x10_u16))

        error = expect_raises(Lc3Vm::UnknownTrap) { machine.step }

        error.vector.should eq(0x10_u16)
        error.address.should eq(0x3000_u16)
        machine.registers[Register::R7].should eq(0x3001_u16)
      end
    end
  end

  describe "traps" do
    context "given OUT (TRAP x21) at 0x3000 and R0 holding 0x0141, 'A' with junk in the high byte" do
      it "then only the low byte is written to the output, as \"A\"" do
        machine = machine_running(Instructions.trap(0x21_u16))
        machine.registers[Register::R0] = 0x0141_u16

        machine.step

        machine.output.to_s.should eq("A")
      end
    end

    context "given OUT (TRAP x21) at 0x3000 and R7 holding 0xBEEF" do
      it "then R7 holds the return address 0x3001" do
        machine = machine_running(Instructions.trap(0x21_u16))
        machine.registers[Register::R7] = 0xBEEF_u16

        machine.step

        machine.registers[Register::R7].should eq(0x3001_u16)
      end
    end

    context "given PUTS (TRAP x22) at 0x3000 and \"Hi!\" stored one character per word at 0x4000" do
      it "then \"Hi!\" is written to the output" do
        machine = machine_running(Instructions.trap(0x22_u16))
        store_string(machine, text: "Hi!", at: 0x4000)
        machine.registers[Register::R0] = 0x4000_u16

        machine.step

        machine.output.to_s.should eq("Hi!")
      end
    end

    context "given PUTSP (TRAP x24) at 0x3000 and \"Hey\" packed two characters per word at 0x4000, low byte first" do
      it "then \"Hey\" is written to the output" do
        machine = machine_running(Instructions.trap(0x24_u16))
        machine.memory[0x4000] = 0x6548_u16
        machine.memory[0x4001] = 0x0079_u16
        machine.registers[Register::R0] = 0x4000_u16

        machine.step

        machine.output.to_s.should eq("Hey")
      end
    end

    context "given GETC (TRAP x20) at 0x3000 and the input holding \"A\"" do
      it "then R0 holds 0x0041 and nothing is written to the output" do
        machine = machine_running(Instructions.trap(0x20_u16), input: "A")

        machine.step

        machine.registers[Register::R0].should eq(0x0041_u16)
        machine.output.to_s.should eq("")
      end
    end

    context "given GETC (TRAP x20) at 0x3000 and the input already at its end" do
      it "then R0 holds 0" do
        machine = machine_running(Instructions.trap(0x20_u16))
        machine.registers[Register::R0] = 0xBEEF_u16

        machine.step

        machine.registers[Register::R0].should eq(0_u16)
      end
    end

    context "given IN (TRAP x23) at 0x3000 and the input holding \"A\"" do
      it "then R0 holds 0x0041 and \"A\" is echoed to the output" do
        machine = machine_running(Instructions.trap(0x23_u16), input: "A")

        machine.step

        machine.registers[Register::R0].should eq(0x0041_u16)
        machine.output.to_s.should eq("A")
      end
    end

    {
      "12\n"     => 12_u16,
      "-1\n"     => 0xFFFF_u16,
      "-32768\n" => 0x8000_u16,
      "  42 \n"  => 42_u16,
      "12"       => 12_u16,
    }.each do |input, expected|
      context "given GETW (TRAP x26) at 0x3000 and the input holding #{input.inspect}" do
        it "then R0 holds 0x#{expected.to_s(16).rjust(4, '0').upcase}" do
          machine = machine_running(Instructions.trap(0x26_u16), input: input)

          machine.step

          machine.registers[Register::R0].should eq(expected)
        end
      end
    end

    {"\n", "abc\n", "65536\n", ""}.each do |input|
      context "given GETW (TRAP x26) at 0x3000 and the input holding #{input.inspect}" do
        it "then the step raises InputReadError" do
          machine = machine_running(Instructions.trap(0x26_u16), input: input)

          expect_raises(Lc3Vm::InputReadError) { machine.step }
        end
      end
    end

    context "given PUTW (TRAP x27) at 0x3000 and R0 holding 0xFFFF" do
      it "then \"65535\" is written to the output" do
        machine = machine_running(Instructions.trap(0x27_u16))
        machine.registers[Register::R0] = 0xFFFF_u16

        machine.step

        machine.output.to_s.should eq("65535")
      end
    end
  end

  describe "#run" do
    context "given ADD R0, R0, #1, then HALT (TRAP x25), then ADD R0, R0, #1 from 0x3000" do
      it "then the machine stops at HALT: R0 holds 1 and the program counter is 0x3002" do
        machine = Factory.machine
        machine.memory[0x3000] = Instructions.add_imm(number(Register::R0), number(Register::R0), 1_u16)
        machine.memory[0x3001] = Instructions.trap(0x25_u16)
        machine.memory[0x3002] = Instructions.add_imm(number(Register::R0), number(Register::R0), 1_u16)

        machine.run

        machine.registers[Register::R0].should eq(1_u16)
        machine.registers[Register::RPC].should eq(0x3002_u16)
      end
    end

    context "given a machine has halted" do
      it "then it is no longer running" do
        machine = Factory.machine
        machine.memory[0x3000] = Instructions.trap(0x25_u16)

        machine.run

        machine.running?.should be_false
      end
    end
  end
end

private def machine_running(word : UInt16, *, input : String = "") : Lc3Vm::Machine
  Factory.machine(input: input).tap do |machine|
    machine.memory[0x3000] = word
    machine.registers[Register::RPC] = 0x3000_u16
  end
end

private def store_string(machine : Lc3Vm::Machine, *, text : String, at address : Int32) : Nil
  text.each_char.with_index do |char, i|
    machine.memory[address + i] = char.ord.to_u16
  end
  machine.memory[address + text.size] = 0_u16
end
