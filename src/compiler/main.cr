require "./compiler"

output_file = ARGV[0]? || "program.obj"
File.open(output_file, "wb") do |file|
  Compiler.compile(file)
end
