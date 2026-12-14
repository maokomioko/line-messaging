require 'optparse'
require_relative 'config'
require_relative 'output'
require_relative 'read_suite'
require_relative 'write_suite'
require_relative 'webhook_runner'

module Live
  class CLI
    USAGE = <<~TEXT.freeze
      Usage: bundle exec bin/live <command> [options]

      Commands:
        read      Run read-only live checks (zero quota, no messages sent)
        write     Run targeted write checks against ONE test userId (Push + 409 retry_key, Multicast, RichMenu lifecycle)
        webhook   Start local webhook receiver & interactive LINE test bot
        exec      Evaluate Ruby code with LineMessaging preconfigured from .env / ENV

      Environment (.env is loaded automatically if present):
        LINE_CHANNEL_SECRET        Channel secret (required for webhooks & stateless v3 tokens)
        LINE_CHANNEL_ACCESS_TOKEN  Long-lived token (omit or pass --stateless to mint stateless v3 tokens)
        LINE_CHANNEL_ID            Channel ID (required for stateless v3 tokens)
        LINE_TEST_USER_ID          Optional default target userId for read/write commands
        LINE_TEST_GROUP_ID         Optional test groupId for read command
    TEXT

    def initialize(output: Output.new, env: ENV)
      @output = output
      @env = env
    end

    def run(argv)
      command, *args = argv
      return print_usage(0) if command.nil? || %w[-h --help help].include?(command)

      dispatch(command, args)
    rescue OptionParser::ParseError, LineMessaging::Error => e
      @output.fail('CLI', e.message)
      1
    end

    private

    def dispatch(command, args)
      case command
      when 'read' then run_read(args)
      when 'write' then run_write(args)
      when 'webhook' then run_webhook(args)
      when 'exec' then run_exec(args)
      else
        @output.fail('CLI', "Unknown command '#{command}'")
        print_usage(1)
      end
    end

    def run_read(args)
      options = parse_options(args, 'Usage: bundle exec bin/live read [options]', user_id: nil, group_id: nil) do |parser, opts|
        parser.on('--user USER_ID', 'Also run read-only checks for this userId') { |val| opts[:user_id] = val }
        parser.on('--group GROUP_ID', 'Also run read-only checks for this groupId') { |val| opts[:group_id] = val }
      end
      Config.load!(env_file: options[:env_file], stateless: options[:stateless], env: @env)
      ReadSuite.new(output: @output, user_id: options[:user_id] || @env['LINE_TEST_USER_ID'], group_id: options[:group_id] || @env['LINE_TEST_GROUP_ID']).run
      @output.ok? ? 0 : 1
    end

    def run_write(args)
      options = parse_options(args, 'Usage: bundle exec bin/live write --to USER_ID [options]', to: nil, pause: false, skip_richmenu: false) do |parser, opts|
        parser.on('--to USER_ID', 'Target LINE userId (or set LINE_TEST_USER_ID)') { |val| opts[:to] = val }
        parser.on('--pause', 'Pause after linking rich menu so you can inspect it in LINE before cleanup') { opts[:pause] = true }
        parser.on('--skip-richmenu', 'Skip RichMenu create/upload/link/delete lifecycle') { opts[:skip_richmenu] = true }
      end
      Config.load!(env_file: options[:env_file], stateless: options[:stateless], env: @env)
      WriteSuite.new(output: @output, user_id: options[:to] || @env['LINE_TEST_USER_ID'], pause: options[:pause], skip_richmenu: options[:skip_richmenu]).run
      @output.ok? ? 0 : 1
    end

    def run_webhook(args)
      options = parse_options(args, 'Usage: bundle exec bin/live webhook [options]', host: '127.0.0.1', port: 4567, webhook_url: nil) do |parser, opts|
        parser.on('--host HOST', 'Bind host (default 127.0.0.1)') { |val| opts[:host] = val }
        parser.on('--port PORT', Integer, 'Listen port (default 4567)') { |val| opts[:port] = val }
        parser.on('--set-webhook URL', 'Temporarily update & test LINE webhook endpoint, restoring previous URL on exit') { |val| opts[:webhook_url] = val }
      end
      Config.load!(env_file: options[:env_file], stateless: options[:stateless], require_secret: true, env: @env)
      WebhookRunner.new(output: @output, host: options[:host], port: options[:port], webhook_url: options[:webhook_url]).run
      0
    end

    def run_exec(args)
      options = parse_options(args, 'Usage: bundle exec bin/live exec [options] "<ruby>"')
      code = args.join(' ').strip
      raise LineMessaging::ArgumentError, 'Pass Ruby code to execute, e.g. bin/live exec "LineMessaging::Bot::Show.new.call"' if code.empty?

      Config.load!(env_file: options[:env_file], stateless: options[:stateless], env: @env)
      print_exec_result(TOPLEVEL_BINDING.eval(code))
    end

    def parse_options(args, usage, **defaults)
      options = { env_file: '.env', stateless: false, **defaults }
      parser = OptionParser.new(usage)
      parser.on('--env FILE', 'Path to .env file (default .env)') { |val| options[:env_file] = val }
      parser.on('--stateless', 'Ignore LINE_CHANNEL_ACCESS_TOKEN and use stateless v3 tokens') { options[:stateless] = true }
      yield(parser, options) if block_given?
      parser.parse!(args)

      options
    end

    def print_exec_result(value)
      return @output.check('exec', value, &:inspect).success? ? 0 : 1 if value.respond_to?(:success?)

      @output.info(value.inspect)
      0
    end

    def print_usage(code)
      @output.info(USAGE)
      code
    end
  end
end
