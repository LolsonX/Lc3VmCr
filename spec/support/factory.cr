module Factory
  extend self

  def machine(*, input : String = "", output : IO = IO::Memory.new) : Lc3Vm::Machine
    Lc3Vm::Machine.new(input: IO::Memory.new(input), output: output)
  end
end
