lib LibC
  fun dup(fd : Int) : Int
end

module ConsoleHelper
  extend self

  def captured_output(& : ->) : String
    saved = IO::FileDescriptor.new(LibC.dup(STDOUT.fd))
    reader, writer = IO.pipe
    reader.read_timeout = 0.2.seconds
    STDOUT.reopen(writer)
    yield
    unflushed_output(reader)
  ensure
    STDOUT.flush
    STDOUT.reopen(saved) if saved
  end

  def with_input(input : String | Bytes, & : -> T) : T forall T
    saved = IO::FileDescriptor.new(LibC.dup(STDIN.fd))
    reader, writer = IO.pipe
    writer.write(input.to_slice)
    writer.close
    STDIN.reopen(reader)
    yield
  ensure
    STDIN.skip_to_end
    STDIN.reopen(saved) if saved
  end

  private def unflushed_output(reader : IO) : String
    buffer = Bytes.new(4096)
    String.new(buffer[0, reader.read(buffer)])
  rescue IO::TimeoutError
    ""
  end
end
