require "./spec_helper"

describe "Loading an object image: the first big-endian word is the origin, and the words after it are copied into memory from that address" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given an image with origin 0x3000 and two words, 0x1234 and 0xABCD" do
    context "when the VM loads it" do
      before_each { machine.load_image(image(origin: 0x3000_u16, words: [0x1234_u16, 0xABCD_u16])) }

      it "then the first word is at the origin, 0x3000" do
        machine.memory[0x3000].should eq(0x1234_u16)
      end

      it "then the second word is at the next address, 0x3001" do
        machine.memory[0x3001].should eq(0xABCD_u16)
      end

      it "then the origin itself is not stored as a program word" do
        machine.memory[0x3002].should eq(0_u16)
      end
    end
  end

  context "given an image with origin 0x4000 and two words, 0xAAAA and 0xBBBB" do
    context "when the VM loads it" do
      before_each { machine.load_image(image(origin: 0x4000_u16, words: [0xAAAA_u16, 0xBBBB_u16])) }

      it "then the first word is at 0x4000" do
        machine.memory[0x4000].should eq(0xAAAA_u16)
      end

      it "then the second word is at 0x4001" do
        machine.memory[0x4001].should eq(0xBBBB_u16)
      end

      it "then 0x3000 stays empty, because the image chose its own address" do
        machine.memory[0x3000].should eq(0_u16)
      end
    end
  end

  context "given the raw bytes 40 00 12 34, written most significant byte first" do
    context "when the VM loads them" do
      before_each { machine.load_image(IO::Memory.new(Bytes[0x40, 0x00, 0x12, 0x34])) }

      it "then 0x1234 is at 0x4000, read big-endian" do
        machine.memory[0x4000].should eq(0x1234_u16)
      end

      it "then nothing is loaded at 0x0040, the little-endian reading of the origin" do
        machine.memory[0x0040].should eq(0_u16)
      end
    end
  end

  context "given an image whose middle word is 0, as data often is" do
    context "when the VM loads it" do
      before_each { machine.load_image(image(origin: 0x3000_u16, words: [0x1111_u16, 0_u16, 0x2222_u16])) }

      it "then the word after the 0 is loaded at 0x3002" do
        machine.memory[0x3002].should eq(0x2222_u16)
      end
    end
  end

  context "given an image with origin 0xFFFF and one word" do
    context "when the VM loads it" do
      before_each { machine.load_image(image(origin: 0xFFFF_u16, words: [0x5555_u16])) }

      it "then the word is at the last address, 0xFFFF" do
        machine.memory[0xFFFF].should eq(0x5555_u16)
      end
    end
  end

  context "given an image that holds only an origin" do
    context "when the VM loads it" do
      before_each { machine.load_image(image(origin: 0x3000_u16, words: [] of UInt16)) }

      it "then memory at the origin stays empty" do
        machine.memory[0x3000].should eq(0_u16)
      end
    end
  end
end

describe "Running a loaded image: the CPU starts at the image's origin instead of 0x3000" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given HALT at 0x3000, and an image with origin 0x4000 holding ADD R0, R0, #1 then HALT" do
    before_each do
      machine.memory[0x3000] = Instructions.trap(0x25_u16)
      machine.load_image(image(origin: 0x4000_u16, words: [
        Instructions.add_imm(number(Register::R0), number(Register::R0), 1_u16),
        Instructions.trap(0x25_u16),
      ]))
    end

    context "when the CPU runs" do
      before_each { machine.run }

      it "then the ADD at the origin has run and R0 holds 1" do
        machine.registers[Register::R0].should eq(1_u16)
      end

      it "then the CPU stops right after the image's HALT, with the program counter at 0x4002" do
        machine.registers[Register::RPC].should eq(0x4002_u16)
      end
    end
  end

  context "given an image with origin 0x3000 holding HALT" do
    context "when the CPU runs" do
      before_each do
        machine.load_image(image(origin: 0x3000_u16, words: [Instructions.trap(0x25_u16)]))
        machine.run
      end

      it "then the CPU stops right after HALT, with the program counter at 0x3001" do
        machine.registers[Register::RPC].should eq(0x3001_u16)
      end
    end
  end
end

describe "Rejecting a malformed image: an image must hold an origin and whole 16-bit words" do
  machine = Factory.machine
  before_each { machine = Factory.machine }

  context "given an empty image, with not even an origin" do
    it "then loading raises InvalidImage" do
      expect_raises(Lc3Vm::InvalidImage) { machine.load_image(IO::Memory.new) }
    end
  end

  context "given a single byte, half of an origin" do
    it "then loading raises InvalidImage" do
      expect_raises(Lc3Vm::InvalidImage) { machine.load_image(IO::Memory.new(Bytes[0x30])) }
    end
  end

  context "given an origin, one word, and one stray byte: 30 00 12 34 56" do
    it "then loading raises InvalidImage" do
      expect_raises(Lc3Vm::InvalidImage) do
        machine.load_image(IO::Memory.new(Bytes[0x30, 0x00, 0x12, 0x34, 0x56]))
      end
    end

    it "then nothing is written to memory, because the image is checked before it is copied" do
      begin
        machine.load_image(IO::Memory.new(Bytes[0x30, 0x00, 0x12, 0x34, 0x56]))
      rescue Lc3Vm::InvalidImage
      end

      machine.memory[0x3000].should eq(0_u16)
    end
  end

  context "given InvalidImage is raised" do
    it "then it is an Lc3Vm::Error, so callers can rescue every VM error in one place" do
      expect_raises(Lc3Vm::Error) { machine.load_image(IO::Memory.new) }
    end
  end
end

describe "Loading from a stream that cannot rewind: the image is read once, so pipes work" do
  context "given the image 40 00 12 34 arriving through a pipe" do
    it "then 0x1234 is loaded at 0x4000" do
      machine = Factory.machine
      reader, writer = IO.pipe
      writer.write(Bytes[0x40, 0x00, 0x12, 0x34])
      writer.close

      machine.load_image(reader)

      machine.memory[0x4000].should eq(0x1234_u16)
    end
  end
end
