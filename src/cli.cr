require "./lc3_vm"

machine = Lc3Vm::Machine.new(input: STDIN, output: STDOUT)

program_path = ARGV[0]? || "program.obj"
begin
  File.open(program_path, "rb") do |file|
    machine.load_image(file)
  end
rescue File::NotFoundError
  STDERR.puts "#{program_path} does not exist"
  exit 1
end

begin
  machine.run
rescue ex : Lc3Vm::Error
  STDERR.puts ex.message
  exit 1
end
