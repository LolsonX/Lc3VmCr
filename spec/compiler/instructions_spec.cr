require "../spec_helper"

private def hex(word : UInt16) : String
  "0x%04X" % word
end

describe Instructions do
  describe ".and_reg" do
    it "encodes AND R0, R1, R2 as 0x5042" do
      hex(Instructions.and_reg(number(Register::R0), number(Register::R1), number(Register::R2))).should eq("0x5042")
    end
  end

  describe ".load_from_register" do
    it "encodes LDR R0, R1, #1 as 0x6041" do
      hex(Instructions.load_from_register(number(Register::R0), number(Register::R1), 1_u16)).should eq("0x6041")
    end

    it "keeps only the low 6 bits of the offset -1" do
      hex(Instructions.load_from_register(number(Register::R0), number(Register::R1), 0xFFFF_u16)).should eq("0x607F")
    end

    it "keeps only the low 6 bits of the most negative offset, -32" do
      hex(Instructions.load_from_register(number(Register::R0), number(Register::R1), 0xFFE0_u16)).should eq("0x6060")
    end
  end

  describe ".load_effective_address" do
    it "encodes LEA R0, #1 as 0xE001" do
      hex(Instructions.load_effective_address(number(Register::R0), 1_u16)).should eq("0xE001")
    end

    it "keeps all 9 bits of the offset -1" do
      hex(Instructions.load_effective_address(number(Register::R0), 0xFFFF_u16)).should eq("0xE1FF")
    end

    it "keeps the sign bit of the most negative offset, -256" do
      hex(Instructions.load_effective_address(number(Register::R0), 0xFF00_u16)).should eq("0xE100")
    end
  end

  describe ".branch" do
    it "encodes BRp #1 as 0x0201" do
      hex(Instructions.branch(0b001_u16, 1_u16)).should eq("0x0201")
    end

    it "leaves the opcode and condition bits alone when the offset is -1" do
      hex(Instructions.branch(0b001_u16, 0xFFFF_u16)).should eq("0x03FF")
    end

    it "leaves the opcode and condition bits alone when the offset is -256" do
      hex(Instructions.branch(0b100_u16, 0xFF00_u16)).should eq("0x0900")
    end
  end

  describe ".jump_to_subroutine_offset" do
    it "leaves the opcode and mode bits alone when the offset is -1024" do
      hex(Instructions.jump_to_subroutine_offset(0xFC00_u16)).should eq("0x4C00")
    end
  end

  describe ".trap" do
    it "encodes TRAP x25 as 0xF025" do
      hex(Instructions.trap(0x25_u16)).should eq("0xF025")
    end

    it "encodes a vector whose bit 5 is clear without setting it" do
      hex(Instructions.trap(0x1F_u16)).should eq("0xF01F")
    end

    it "keeps only the low 8 bits of the vector" do
      hex(Instructions.trap(0xFF25_u16)).should eq("0xF025")
    end
  end

  describe "3-bit fields" do
    {
      "add_imm dr"                      => -> { Instructions.add_imm(8_u16, 0_u16, 0_u16) },
      "add_imm src1"                    => -> { Instructions.add_imm(0_u16, 8_u16, 0_u16) },
      "add_reg dr"                      => -> { Instructions.add_reg(8_u16, 0_u16, 0_u16) },
      "add_reg src1"                    => -> { Instructions.add_reg(0_u16, 8_u16, 0_u16) },
      "add_reg src2"                    => -> { Instructions.add_reg(0_u16, 0_u16, 8_u16) },
      "and_imm dr"                      => -> { Instructions.and_imm(8_u16, 0_u16, 0_u16) },
      "and_imm src1"                    => -> { Instructions.and_imm(0_u16, 8_u16, 0_u16) },
      "and_reg dr"                      => -> { Instructions.and_reg(8_u16, 0_u16, 0_u16) },
      "and_reg src1"                    => -> { Instructions.and_reg(0_u16, 8_u16, 0_u16) },
      "and_reg src2"                    => -> { Instructions.and_reg(0_u16, 0_u16, 8_u16) },
      "load dr"                         => -> { Instructions.load(8_u16, 0_u16) },
      "load_indirect dr"                => -> { Instructions.load_indirect(8_u16, 0_u16) },
      "load_from_register dr"           => -> { Instructions.load_from_register(8_u16, 0_u16, 0_u16) },
      "load_from_register baser"        => -> { Instructions.load_from_register(0_u16, 8_u16, 0_u16) },
      "load_effective_address dr"       => -> { Instructions.load_effective_address(8_u16, 0_u16) },
      "not dr"                          => -> { Instructions.not(8_u16, 0_u16) },
      "not src"                         => -> { Instructions.not(0_u16, 8_u16) },
      "store source"                    => -> { Instructions.store(8_u16, 0_u16) },
      "store_indirect source"           => -> { Instructions.store_indirect(8_u16, 0_u16) },
      "store_from_register source"      => -> { Instructions.store_from_register(8_u16, 0_u16, 0_u16) },
      "store_from_register baser"       => -> { Instructions.store_from_register(0_u16, 8_u16, 0_u16) },
      "jump baser"                      => -> { Instructions.jump(8_u16) },
      "jump_to_subroutine_direct baser" => -> { Instructions.jump_to_subroutine_direct(8_u16) },
      "branch condition"                => -> { Instructions.branch(8_u16, 0_u16) },
    }.each do |field, encode|
      it "raises ArgumentError when #{field} is 8" do
        expect_raises(ArgumentError, "8 cannot be greater than 7") { encode.call }
      end
    end

    it "accepts 7, the highest register, in every field" do
      hex(Instructions.add_reg(7_u16, 7_u16, 7_u16)).should eq("0x1FC7")
    end
  end
end
