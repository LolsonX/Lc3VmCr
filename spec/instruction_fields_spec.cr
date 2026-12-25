require "./spec_helper"

describe "Reading the fields of a 16-bit instruction" do
  context "given the instruction AND R2, R7, R7 (0x55C7), whose opcode, destination and both sources are all different fields" do
    context "when the CPU reads its opcode from bits 15 to 12" do
      it "then it finds 5, the opcode of AND" do
        Lc3Vm.operation(0x55C7_u16).should eq(5_u16)
      end
    end

    context "when the CPU reads its destination register from bits 11 to 9" do
      it "then it finds R2, ignoring the R7 in the source fields next to it" do
        Lc3Vm.extract_dr(0x55C7_u16).should eq(number(Register::R2))
      end
    end

    context "when the CPU reads its first source register from bits 8 to 6" do
      it "then it finds R7" do
        Lc3Vm.extract_src1(0x55C7_u16).should eq(number(Register::R7))
      end
    end

    context "when the CPU reads its second source register from bits 2 to 0" do
      it "then it finds R7" do
        Lc3Vm.extract_src2(0x55C7_u16).should eq(number(Register::R7))
      end
    end
  end

  context "given the instruction ADD R7, R0, #0 (0x1E20), which names the highest destination register" do
    context "when the CPU reads its opcode" do
      it "then it finds 1, the opcode of ADD" do
        Lc3Vm.operation(0x1E20_u16).should eq(1_u16)
      end
    end

    context "when the CPU reads its destination register" do
      it "then it finds R7" do
        Lc3Vm.extract_dr(0x1E20_u16).should eq(number(Register::R7))
      end
    end
  end

  context "given the instruction TRAP x25 (0xF025), which halts the program" do
    context "when the CPU reads its opcode" do
      it "then it finds 15, the opcode of TRAP" do
        Lc3Vm.operation(0xF025_u16).should eq(15_u16)
      end
    end

    context "when the CPU looks up the trap routine, whose table starts at trap x20" do
      it "then it uses entry 5 of the trap table" do
        Lc3Vm.extract_trap_vector(0xF025_u16).should eq(5_u16)
      end
    end
  end
end

describe "Reading the 5-bit constant of ADD and AND as a signed number" do
  context "given ADD R0, R0, #15 (0x102F), the largest positive constant that fits in 5 bits" do
    context "when the CPU reads the constant" do
      it "then it is 15" do
        Lc3Vm.extract_value(0x102F_u16).should eq(15_u16)
      end
    end
  end

  context "given ADD R0, R0, #-1 (0x103F), whose 5-bit constant is 11111" do
    context "when the CPU widens the constant to 16 bits" do
      it "then it is -1 (0xFFFF), with the sign bit copied into the upper bits" do
        Lc3Vm.extract_value(0x103F_u16).should eq(0xFFFF_u16)
      end
    end
  end

  context "given ADD R0, R0, #-16 (0x1030), the most negative constant that fits in 5 bits" do
    context "when the CPU widens the constant to 16 bits" do
      it "then it is -16 (0xFFF0)" do
        Lc3Vm.extract_value(0x1030_u16).should eq(0xFFF0_u16)
      end
    end
  end
end

describe "Reading the offset at the bottom of an instruction" do
  context "given LD R7, #1 (0x2E01), whose 9-bit offset sits right below destination register R7" do
    context "when the CPU reads the low 9 bits as the offset" do
      it "then the offset is 1, without any bits of the register" do
        Lc3Vm.extract_offset(0x2E01_u16, 9_u16).should eq(1_u16)
      end
    end
  end

  context "given LDR R0, R7, #3 (0x61C3), whose 6-bit offset sits right below base register R7" do
    context "when the CPU reads the low 6 bits as the offset" do
      it "then the offset is 3, without any bits of the register" do
        Lc3Vm.extract_offset(0x61C3_u16, 6_u16).should eq(3_u16)
      end
    end
  end

  context "given JSR with the largest positive 11-bit offset (0x4BFF), where bit 11 marks offset mode" do
    context "when the CPU reads the low 11 bits as the offset" do
      it "then the offset is 0x3FF, without the mode bit" do
        Lc3Vm.extract_offset(0x4BFF_u16, 11_u16).should eq(0x03FF_u16)
      end
    end
  end
end
