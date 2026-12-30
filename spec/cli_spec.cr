require "./spec_helper"
require "file_utils"

record CliResult, status : Process::Status, output : String, error : String

CLI_BINARY = File.tempname("lc3_vm_cli_spec")

CLI_TIMEOUT = 5.seconds

private def run_cli(*, chdir : String) : CliResult
  run_cli_with([] of String, chdir: chdir)
end

private def run_cli(*arguments : String) : CliResult
  run_cli_with(arguments.to_a)
end

private def run_cli_with(arguments : Array(String), *, chdir : String? = nil) : CliResult
  output = IO::Memory.new
  error = IO::Memory.new
  process = Process.new(CLI_BINARY, arguments, input: Process::Redirect::Close, output: output, error: error, chdir: chdir)
  finished = Channel(Process::Status).new
  spawn { finished.send(process.wait) }

  select
  when status = finished.receive
    CliResult.new(status: status, output: output.to_s, error: error.to_s)
  when timeout(CLI_TIMEOUT)
    process.terminate
    fail "bin/lc3_vm #{arguments.join(' ')} still running after #{CLI_TIMEOUT}: it loaded the image and ran it instead of rejecting it"
  end
end

private def write_temporary(bytes : Bytes) : String
  File.tempname("lc3_image", ".obj").tap { |path| File.write(path, bytes) }
end

private def write_temporary(*, origin : UInt16, words : Array(UInt16)) : String
  write_temporary(image(origin: origin, words: words).to_slice)
end

private def main_program : Array(UInt16)
  [
    Instructions.load(number(Register::R0), 2_u16),
    Instructions.trap(0x21_u16),
    Instructions.trap(0x25_u16),
  ]
end

private def halt_data : Array(UInt16)
  [Instructions.trap(0x25_u16)]
end

describe "CLI: bin/lc3_vm path/to/program.obj reports a bad program file on stderr and exits with status 1" do
  Spec.before_suite do
    Process.run("crystal", ["build", "src/cli.cr", "-o", CLI_BINARY], output: STDOUT, error: STDERR)
  end

  Spec.after_suite { File.delete?(CLI_BINARY) }

  context "given a path to a file that does not exist" do
    path = "no/such/program.obj"

    it "then it exits with status 1" do
      run_cli(path).status.exit_code.should eq(1)
    end

    it "then stderr names the missing path" do
      run_cli(path).error.should contain(path)
    end
  end

  context "given a file with an odd number of bytes" do
    it "then it exits with status 1" do
      path = write_temporary(Bytes[0x30, 0x00, 0x12])

      run_cli(path).status.exit_code.should eq(1)
    ensure
      File.delete?(path) if path
    end

    it "then stderr names the file, so the user knows which image is broken" do
      path = write_temporary(Bytes[0x30, 0x00, 0x12])

      run_cli(path).error.should contain(path)
    ensure
      File.delete?(path) if path
    end
  end

  context "given an empty file" do
    it "then it exits with status 1 and names the file on stderr" do
      path = write_temporary(Bytes.empty)
      result = run_cli(path)

      result.status.exit_code.should eq(1)
      result.error.should contain(path)
    ensure
      File.delete?(path) if path
    end
  end
end

describe "CLI: bin/lc3_vm a.obj b.obj loads every image in order, and the last one loaded sets where the CPU starts" do
  context "given main.obj at 0x3000 (LD R0 from 0x3003, OUT, HALT) and data.obj at 0x3003 holding 0xF025" do
    main_path = ""
    data_path = ""

    before_each do
      main_path = write_temporary(origin: 0x3000_u16, words: main_program)
      data_path = write_temporary(origin: 0x3003_u16, words: halt_data)
    end

    after_each do
      File.delete?(main_path)
      File.delete?(data_path)
    end

    context "when run as lc3_vm data.obj main.obj, with main last" do
      it "then the CPU starts at main's origin and prints the low byte of the data word, '%'" do
        run_cli(data_path, main_path).output.should eq("%")
      end

      it "then it exits with status 0" do
        run_cli(data_path, main_path).status.exit_code.should eq(0)
      end
    end

    context "when run as lc3_vm main.obj data.obj, with data last" do
      it "then the CPU starts at data's origin, 0x3003, runs HALT at once, and prints nothing" do
        run_cli(main_path, data_path).output.should eq("")
      end
    end
  end

  context "given a valid first image and an odd-sized second image" do
    valid_path = ""
    broken_path = ""

    before_each do
      valid_path = write_temporary(origin: 0x3000_u16, words: halt_data)
      broken_path = write_temporary(Bytes[0x30, 0x00, 0x12])
    end

    after_each do
      File.delete?(valid_path)
      File.delete?(broken_path)
    end

    it "then it exits with status 1 without running" do
      run_cli(valid_path, broken_path).status.exit_code.should eq(1)
    end

    it "then stderr names the broken second file" do
      run_cli(valid_path, broken_path).error.should contain(broken_path)
    end

    it "then stderr does not blame the valid first file" do
      run_cli(valid_path, broken_path).error.should_not contain(valid_path)
    end
  end

  context "given a valid first image and a second path that does not exist" do
    valid_path = ""
    missing_path = "no/such/second.obj"

    before_each { valid_path = write_temporary(origin: 0x3000_u16, words: halt_data) }
    after_each { File.delete?(valid_path) }

    it "then it exits with status 1 and names the missing path on stderr" do
      result = run_cli(valid_path, missing_path)

      result.status.exit_code.should eq(1)
      result.error.should contain(missing_path)
    end
  end

  context "given no paths, in a directory without program.obj" do
    directory = ""

    before_each { directory = File.tempname("lc3_cli_dir").tap { |path| Dir.mkdir(path) } }
    after_each { FileUtils.rm_rf(directory) }

    it "then it exits with status 1" do
      run_cli(chdir: directory).status.exit_code.should eq(1)
    end

    it "then stderr names the default file it looked for, program.obj" do
      run_cli(chdir: directory).error.should contain("program.obj")
    end
  end

  context "given no paths, in a directory whose program.obj prints 'A' (LD R0 from 0x3003, OUT, HALT, then 0x0041)" do
    directory = ""

    before_each do
      directory = File.tempname("lc3_cli_dir").tap { |path| Dir.mkdir(path) }
      File.write(File.join(directory, "program.obj"), image(origin: 0x3000_u16, words: main_program + [0x0041_u16]).to_slice)
    end

    after_each { FileUtils.rm_rf(directory) }

    it "then it loads ./program.obj by default and prints 'A'" do
      run_cli(chdir: directory).output.should eq("A")
    end

    it "then it exits with status 0" do
      run_cli(chdir: directory).status.exit_code.should eq(0)
    end
  end
end
