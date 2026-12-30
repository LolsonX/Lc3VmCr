require "./spec_helper"

{% if flag?(:lc3_2019) %}
  describe "Revision: built with -Dlc3_2019, the VM follows the 2019 revision of the instruction set" do
    machine = Factory.machine
    before_each { machine = Factory.machine }

    it "then the revision is Rev2019" do
      machine.revision.should eq(Lc3Vm::Revisions::ISARevision::Rev2019)
    end

    context "given the program counter is at 0x3000 and the Z flag is set" do
      before_each do
        machine.registers[Register::RPC] = 0x3000_u16
        machine.registers[Register::RCND] = Lc3Vm::Flags::FZ.value
      end

      context "when the CPU computes the address one step past the program counter into R0 (LEA R0, #1)" do
        before_each { machine.execute(Instructions.load_effective_address(number(Register::R0), 1_u16)) }

        it "then R0 still holds the address 0x3001" do
          machine.registers[Register::R0].should eq(0x3001_u16)
        end

        it "then the Z flag is left as it was" do
          machine.registers[Register::RCND].should eq(Lc3Vm::Flags::FZ.value)
        end
      end
    end
  end
{% else %}
  describe "Revision: built without flags, the VM follows the original instruction set" do
    machine = Factory.machine
    before_each { machine = Factory.machine }

    it "then the revision is Original" do
      machine.revision.should eq(Lc3Vm::Revisions::ISARevision::Original)
    end

    context "given the program counter is at 0x3000 and the Z flag is set" do
      before_each do
        machine.registers[Register::RPC] = 0x3000_u16
        machine.registers[Register::RCND] = Lc3Vm::Flags::FZ.value
      end

      context "when the CPU computes the address one step past the program counter into R0 (LEA R0, #1)" do
        before_each { machine.execute(Instructions.load_effective_address(number(Register::R0), 1_u16)) }

        it "then the Z flag is replaced by the FP flag, because 0x3001 is positive" do
          machine.registers[Register::RCND].should eq(Lc3Vm::Flags::FP.value)
        end
      end
    end

    context "given the program counter is at 0x8000, an address with bit 15 set" do
      before_each { machine.registers[Register::RPC] = 0x8000_u16 }

      context "when the CPU computes the address one step past the program counter into R0 (LEA R0, #1)" do
        before_each { machine.execute(Instructions.load_effective_address(number(Register::R0), 1_u16)) }

        it "then the condition register holds only the FN flag, because 0x8001 reads as negative" do
          machine.registers[Register::RCND].should eq(Lc3Vm::Flags::FN.value)
        end
      end
    end
  end
{% end %}
