require "./lc3_vm"

Lc3Vm.reset

program_path = ARGV[0]? || "program.bin"
begin
  File.open(program_path, "rb") do |file|
    Lc3Vm.load_image(file)
  end
rescue File::NotFoundError
  STDERR.puts "#{program_path} does not exist"
  exit 1
end

Lc3Vm.start
