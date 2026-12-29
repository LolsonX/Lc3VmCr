require "./lc3_vm"

Lc3Vm.reset

program_path = ARGV[0]? || "program.obj"
begin
  File.open(program_path, "rb") do |file|
    Lc3Vm.load_image(file)
  end
rescue File::NotFoundError
  STDERR.puts "#{program_path} does not exist"
  exit 1
end

begin
  Lc3Vm.start
rescue e : Lc3Vm::Error
  STDERR.puts e.message
  exit(1)
end
