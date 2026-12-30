require "spec"
require "../src/compiler/instructions"
require "../src/lc3_vm"
require "./support/support"

alias Register = Lc3Vm::Registers

def number(register : Register) : UInt16
  register.value.to_u16
end

def image(words : Array(UInt16)) : IO::Memory
  IO::Memory.new.tap do |io|
    words.each { |word| io.write_bytes(word) }
    io.rewind
  end
end
