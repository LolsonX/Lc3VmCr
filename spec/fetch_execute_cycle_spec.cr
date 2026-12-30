require "./spec_helper"

describe "Fetch-execute cycle: one step fetches the instruction at the program counter, moves the counter to the next word, then executes" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given ADD R0, R1, #1 is stored at 0x3000 and the program counter is at 0x3000" do
    before_each do
      machine.memory[0x3000] = Instructions.add_imm(number(Register::R0), number(Register::R1), 1_u16)
      machine.registers[Register::RPC] = 0x3000_u16
    end

    context "when the CPU takes one step" do
      before_each { machine.step }

      it "then the instruction has run and R0 holds 1" do
        machine.registers[Register::R0].should eq(1_u16)
      end

      it "then the program counter points at the next instruction, 0x3001" do
        machine.registers[Register::RPC].should eq(0x3001_u16)
      end
    end

    context "when the CPU takes two steps and 0x3001 holds ADD R0, R0, #1" do
      before_each do
        machine.memory[0x3001] = Instructions.add_imm(number(Register::R0), number(Register::R0), 1_u16)
        2.times { machine.step }
      end

      it "then both instructions have run and R0 holds 2" do
        machine.registers[Register::R0].should eq(2_u16)
      end

      it "then the program counter is at 0x3002" do
        machine.registers[Register::RPC].should eq(0x3002_u16)
      end
    end
  end

  context "given LEA R0, #0 is stored at 0x3000 and the program counter is at 0x3000" do
    before_each do
      machine.memory[0x3000] = Instructions.load_effective_address(number(Register::R0), 0_u16)
      machine.registers[Register::RPC] = 0x3000_u16
    end

    context "when the CPU takes one step" do
      before_each { machine.step }

      it "then R0 holds 0x3001, because the offset counts from the next instruction" do
        machine.registers[Register::R0].should eq(0x3001_u16)
      end
    end
  end

  context "given LD R0, #0 is stored at 0x3000, 0x3001 holds 0x0042, and the program counter is at 0x3000" do
    before_each do
      machine.memory[0x3000] = Instructions.load(number(Register::R0), 0_u16)
      machine.memory[0x3001] = 0x0042_u16
      machine.registers[Register::RPC] = 0x3000_u16
    end

    context "when the CPU takes one step" do
      before_each { machine.step }

      it "then R0 holds 0x0042, the word right after the instruction" do
        machine.registers[Register::R0].should eq(0x0042_u16)
      end
    end
  end

  context "given JMP R2 is stored at 0x3000, R2 holds 0x2000, and the program counter is at 0x3000" do
    before_each do
      machine.memory[0x3000] = Instructions.jump(number(Register::R2))
      machine.registers[Register::R2] = 0x2000_u16
      machine.registers[Register::RPC] = 0x3000_u16
    end

    context "when the CPU takes one step" do
      before_each { machine.step }

      it "then the program counter is exactly 0x2000, not one word past it" do
        machine.registers[Register::RPC].should eq(0x2000_u16)
      end
    end
  end

  context "given JSR #4 is stored at 0x3000 and the program counter is at 0x3000" do
    before_each do
      machine.memory[0x3000] = Instructions.jump_to_subroutine_offset(4_u16)
      machine.registers[Register::RPC] = 0x3000_u16
    end

    context "when the CPU takes one step" do
      before_each { machine.step }

      it "then the program counter is 0x3005, four words past the next instruction" do
        machine.registers[Register::RPC].should eq(0x3005_u16)
      end

      it "then R7 holds 0x3001, the instruction to come back to after the subroutine" do
        machine.registers[Register::R7].should eq(0x3001_u16)
      end
    end
  end

  context "given the condition flags match and the program counter is at 0x3000" do
    before_each do
      machine.registers[Register::RCND] = 1_u16
      machine.registers[Register::RPC] = 0x3000_u16
    end

    context "when the CPU steps over BR #0 stored at 0x3000" do
      before_each do
        machine.memory[0x3000] = Instructions.branch(1_u16, 0_u16)
        machine.step
      end

      it "then the program counter is 0x3001, the same as not branching" do
        machine.registers[Register::RPC].should eq(0x3001_u16)
      end
    end

    context "when the CPU steps over BR #-1 (offset 0x1FF) stored at 0x3000" do
      before_each do
        machine.memory[0x3000] = Instructions.branch(1_u16, 0x01FF_u16)
        machine.step
      end

      it "then the program counter is back at 0x3000, the branch itself" do
        machine.registers[Register::RPC].should eq(0x3000_u16)
      end
    end
  end

  context "given the program counter is at 0xFFFF, the last address" do
    before_each { machine.registers[Register::RPC] = 0xFFFF_u16 }

    context "when the CPU takes one step" do
      before_each { machine.step }

      it "then the program counter wraps around to 0x0000 instead of raising OverflowError" do
        machine.registers[Register::RPC].should eq(0x0000_u16)
      end
    end
  end
end

describe "Running a program: the CPU steps from 0x3000 until the program halts" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given ADD R0, R0, #1 at 0x3000 and HALT (TRAP x25) at 0x3001" do
    before_each do
      machine.memory[0x3000] = Instructions.add_imm(number(Register::R0), number(Register::R0), 1_u16)
      machine.memory[0x3001] = Instructions.trap(0x25_u16)
    end

    context "when the CPU runs the program" do
      before_each { machine.run }

      it "then the instruction before HALT has run and R0 holds 1" do
        machine.registers[Register::R0].should eq(1_u16)
      end

      it "then the CPU stops right after HALT, with the program counter at 0x3002" do
        machine.registers[Register::RPC].should eq(0x3002_u16)
      end
    end
  end
end
