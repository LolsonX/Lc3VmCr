require "../spec_helper"
require "../../src/compiler/compiler"

private def compiled_bytes : Bytes
  IO::Memory.new
    .tap { |io| Compiler.compile(io) }
    .to_slice
end

private def compiled_image : IO::Memory
  IO::Memory.new(compiled_bytes)
end

describe Compiler do
  describe ".compile" do
    it "writes the origin 0x3000 first, most significant byte first" do
      compiled_bytes[0, 2].should eq(Bytes[0x30, 0x00])
    end

    it "writes the first instruction, TRAP x26, big-endian right after the origin" do
      compiled_bytes[2, 2].should eq(Bytes[0xF0, 0x26])
    end

    it "writes one origin word plus one word per instruction" do
      compiled_bytes.size.should eq((Compiler::PROGRAM.size + 1) * 2)
    end

    context "when the VM loads the compiled image" do
      it "then the program occupies memory from 0x3000, word for word" do
        machine = Factory.machine
        machine.load_image(compiled_image)

        machine.memory[0x3000...0x3000 + Compiler::PROGRAM.size].should eq(Compiler::PROGRAM)
      end

      it "then the word after the program stays empty" do
        machine = Factory.machine
        machine.load_image(compiled_image)

        machine.memory[0x3000 + Compiler::PROGRAM.size].should eq(0_u16)
      end
    end

    context "when the VM runs the compiled image with the inputs 2 and 3" do
      it "then it prints their sum, 5" do
        output = IO::Memory.new
        machine = Factory.machine(input: "2\n3\n", output: output)
        machine.load_image(compiled_image)

        machine.run

        output.to_s.should eq("5")
      end
    end
  end
end
