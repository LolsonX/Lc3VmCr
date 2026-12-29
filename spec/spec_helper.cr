require "spec"
require "./helpers/*"
require "../src/compiler/instructions"
require "../src/lc3_vm"

alias Register = Lc3Vm::Registers

Spec.before_each { Lc3Vm.reset }
Spec.after_each { Lc3Vm.reset }

def number(register : Register) : UInt16
  register.value.to_u16
end

def image(words : Array(UInt16)) : IO::Memory
  IO::Memory.new.tap do |io|
    words.each { |word| io.write_bytes(word) }
    io.rewind
  end
end
