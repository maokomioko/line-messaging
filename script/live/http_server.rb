require 'socket'

module Live
  class HttpServer
    MAX_BODY_BYTES = 5 * 1024 * 1024
    READ_TIMEOUT = 10
    STATUS_TEXT = { 200 => 'OK', 400 => 'Bad Request', 401 => 'Unauthorized', 404 => 'Not Found', 413 => 'Payload Too Large', 500 => 'Internal Server Error' }.freeze

    attr_reader :port

    def initialize(host: '127.0.0.1', port: 4567, &handler)
      @host = host
      @requested_port = port
      @handler = handler
      @server = nil
      @port = nil
      @running = false
    end

    def start
      @server = TCPServer.new(@host, @requested_port)
      @port = @server.addr[1]
      @running = true
      @thread = Thread.new { accept_loop }
    end

    def stop
      @running = false
      @server&.close unless @server&.closed?
      @thread&.join(2)
    end

    private

    def accept_loop
      Thread.new(@server.accept) { |client| serve(client) } while @running
    rescue IOError, Errno::EBADF
      nil
    end

    def serve(socket)
      socket.binmode
      request = read_request(socket)
      return unless request

      status, content_type, body = request == :too_large ? [413, 'application/json', '{"error":"payload too large"}'] : @handler.call(**request)
      write_response(socket, status, content_type, body)
    rescue StandardError => e
      write_response(socket, 500, 'application/json', Oj.dump({ error: e.message }, mode: :compat))
    ensure
      socket.close unless socket.closed?
    end

    def read_request(socket)
      method, raw_path = read_line(socket)&.split(' ', 3)
      return unless method && raw_path

      headers = read_headers(socket)
      body = read_body(socket, headers)
      body == :too_large ? :too_large : { method: method.upcase, path: raw_path.split('?', 2).first, headers:, body: }
    end

    def read_headers(socket)
      headers = {}
      while (line = read_line(socket))
        break if ["\r\n", "\n"].include?(line)

        name, value = line.split(':', 2)
        headers[name.strip.downcase] = value.strip if name && value
      end

      headers
    end

    def read_body(socket, headers)
      return read_chunked_body(socket) if headers['transfer-encoding']&.downcase&.include?('chunked')

      length = headers['content-length'].to_i
      return ''.b if length <= 0

      length > MAX_BODY_BYTES ? :too_large : read_exact(socket, length)
    end

    def read_chunked_body(socket)
      chunks = ''.b
      while (size_line = read_line(socket))
        chunk_size = size_line.split(';', 2).first.to_i(16)
        break if chunk_size.zero?
        return :too_large if chunks.bytesize + chunk_size > MAX_BODY_BYTES

        chunks << read_exact(socket, chunk_size)
        read_line(socket)
      end

      chunks
    end

    def read_line(socket)
      socket.gets("\n") if socket.wait_readable(READ_TIMEOUT)
    end

    def read_exact(socket, length)
      buffer = ''.b
      buffer << socket.readpartial(length - buffer.bytesize) while buffer.bytesize < length && socket.wait_readable(READ_TIMEOUT)

      buffer
    rescue EOFError
      buffer
    end

    def write_response(socket, status, content_type, body)
      payload = body.to_s.b
      response = "HTTP/1.1 #{status} #{STATUS_TEXT.fetch(status, 'OK')}\r\n" \
                 "Content-Type: #{content_type}\r\nContent-Length: #{payload.bytesize}\r\nConnection: close\r\n\r\n#{payload}"
      socket.write(response)
    rescue IOError, Errno::EPIPE, Errno::ECONNRESET
      nil
    end
  end
end
