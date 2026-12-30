require "./lc3_vm"

def load_file(machine : Lc3Vm::Machine, program_path : String) : Nil
  File.open(program_path, "rb") do |file|
    machine.load_image(file)
  end
rescue ex : Lc3Vm::InvalidImage
  STDERR.puts "#{program_path}: #{ex.message}"
  exit 1
rescue ex : File::Error
  STDERR.puts ex.message
  exit 1
end

machine = Lc3Vm::Machine.new(input: STDIN, output: STDOUT)

(ARGV.empty? ? ["program.obj"] : ARGV).each do |program_path|
  load_file(machine, program_path)
end

begin
  machine.run
rescue ex : Lc3Vm::Error
  STDERR.puts ex.message
  exit 1
end
