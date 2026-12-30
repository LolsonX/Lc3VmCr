require "./spec_helper"

describe "Reading the fields of a 16-bit instruction" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given the instruction AND R2, R7, R7 (0x55C7), whose opcode, destination and both sources are all different fields" do
    context "when the CPU reads its opcode from bits 15 to 12" do
      it "then it finds 5, the opcode of AND" do
        machine.operation(0x55C7_u16).should eq(5_u16)
      end
    end

    context "when the CPU reads its destination register from bits 11 to 9" do
      it "then it finds R2, ignoring the R7 in the source fields next to it" do
        machine.extract_dr(0x55C7_u16).should eq(number(Register::R2))
      end
    end

    context "when the CPU reads its first source register from bits 8 to 6" do
      it "then it finds R7" do
        machine.extract_src1(0x55C7_u16).should eq(number(Register::R7))
      end
    end

    context "when the CPU reads its second source register from bits 2 to 0" do
      it "then it finds R7" do
        machine.extract_src2(0x55C7_u16).should eq(number(Register::R7))
      end
    end
  end

  context "given the instruction ADD R7, R0, #0 (0x1E20), which names the highest destination register" do
    context "when the CPU reads its opcode" do
      it "then it finds 1, the opcode of ADD" do
        machine.operation(0x1E20_u16).should eq(1_u16)
      end
    end

    context "when the CPU reads its destination register" do
      it "then it finds R7" do
        machine.extract_dr(0x1E20_u16).should eq(number(Register::R7))
      end
    end
  end

  context "given the instruction TRAP x25 (0xF025), which halts the program" do
    context "when the CPU reads its opcode" do
      it "then it finds 15, the opcode of TRAP" do
        machine.operation(0xF025_u16).should eq(15_u16)
      end
    end

    context "when the CPU decodes TRAP x25" do
      it "then the trap vector is 0x25" do
        machine.extract_trap_vector(0xF025_u16).should eq(0x25_u16)
      end
    end
  end
end

describe "Reading the 5-bit constant of ADD and AND as a signed number" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given ADD R0, R0, #15 (0x102F), the largest positive constant that fits in 5 bits" do
    context "when the CPU reads the constant" do
      it "then it is 15" do
        machine.extract_value(0x102F_u16).should eq(15_u16)
      end
    end
  end

  context "given ADD R0, R0, #-1 (0x103F), whose 5-bit constant is 11111" do
    context "when the CPU widens the constant to 16 bits" do
      it "then it is -1 (0xFFFF), with the sign bit copied into the upper bits" do
        machine.extract_value(0x103F_u16).should eq(0xFFFF_u16)
      end
    end
  end

  context "given ADD R0, R0, #-16 (0x1030), the most negative constant that fits in 5 bits" do
    context "when the CPU widens the constant to 16 bits" do
      it "then it is -16 (0xFFF0)" do
        machine.extract_value(0x1030_u16).should eq(0xFFF0_u16)
      end
    end
  end
end

describe "Reading the offset at the bottom of an instruction" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given LD R7, #1 (0x2E01), whose 9-bit offset sits right below destination register R7" do
    context "when the CPU reads the low 9 bits as the offset" do
      it "then the offset is 1, without any bits of the register" do
        machine.extract_offset(0x2E01_u16, 9_u16).should eq(1_u16)
      end
    end
  end

  context "given LDR R0, R7, #3 (0x61C3), whose 6-bit offset sits right below base register R7" do
    context "when the CPU reads the low 6 bits as the offset" do
      it "then the offset is 3, without any bits of the register" do
        machine.extract_offset(0x61C3_u16, 6_u16).should eq(3_u16)
      end
    end
  end

  context "given JSR with the largest positive 11-bit offset (0x4BFF), where bit 11 marks offset mode" do
    context "when the CPU reads the low 11 bits as the offset" do
      it "then the offset is 0x3FF, without the mode bit" do
        machine.extract_offset(0x4BFF_u16, 11_u16).should eq(0x03FF_u16)
      end
    end
  end
end

describe "Reading the offset at the bottom of an instruction as a signed number" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given LDR R0, R0, #-1 (0x603F), whose 6-bit offset is 111111" do
    context "when the CPU widens the offset to 16 bits" do
      it "then the offset is -1 (0xFFFF)" do
        machine.extract_offset(0x603F_u16, 6_u16).should eq(0xFFFF_u16)
      end
    end
  end

  context "given LDR R0, R0, #-32 (0x6020), the most negative offset that fits in 6 bits" do
    context "when the CPU widens the offset to 16 bits" do
      it "then the offset is -32 (0xFFE0)" do
        machine.extract_offset(0x6020_u16, 6_u16).should eq(0xFFE0_u16)
      end
    end
  end

  context "given LDR R0, R0, #31 (0x601F), the largest positive offset that fits in 6 bits" do
    context "when the CPU widens the offset to 16 bits" do
      it "then the offset stays 31" do
        machine.extract_offset(0x601F_u16, 6_u16).should eq(0x001F_u16)
      end
    end
  end

  context "given BRnzp #-1 (0x0FFF), whose 9-bit offset is 111111111" do
    context "when the CPU widens the offset to 16 bits" do
      it "then the offset is -1 (0xFFFF)" do
        machine.extract_offset(0x0FFF_u16, 9_u16).should eq(0xFFFF_u16)
      end
    end
  end

  context "given BRnzp #-256 (0x0F00), the most negative offset that fits in 9 bits" do
    context "when the CPU widens the offset to 16 bits" do
      it "then the offset is -256 (0xFF00)" do
        machine.extract_offset(0x0F00_u16, 9_u16).should eq(0xFF00_u16)
      end
    end
  end

  context "given BRnzp #255 (0x0EFF), the largest positive offset that fits in 9 bits, with the condition bits right above it" do
    context "when the CPU widens the offset to 16 bits" do
      it "then the offset stays 255, because bit 8 is the sign and the condition bits are not" do
        machine.extract_offset(0x0EFF_u16, 9_u16).should eq(0x00FF_u16)
      end
    end
  end

  context "given BRnzp #0 (0x0E00)" do
    context "when the CPU widens the offset to 16 bits" do
      it "then the offset stays 0" do
        machine.extract_offset(0x0E00_u16, 9_u16).should eq(0x0000_u16)
      end
    end
  end

  context "given JSR #-1 (0x4FFF), whose 11-bit offset is all ones" do
    context "when the CPU widens the offset to 16 bits" do
      it "then the offset is -1 (0xFFFF)" do
        machine.extract_offset(0x4FFF_u16, 11_u16).should eq(0xFFFF_u16)
      end
    end
  end

  context "given JSR #-1024 (0x4C00), the most negative offset that fits in 11 bits" do
    context "when the CPU widens the offset to 16 bits" do
      it "then the offset is -1024 (0xFC00)" do
        machine.extract_offset(0x4C00_u16, 11_u16).should eq(0xFC00_u16)
      end
    end
  end
end
