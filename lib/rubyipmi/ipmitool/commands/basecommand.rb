# frozen_string_literal: true

require 'rubyipmi/ipmitool/errorcodes'

module Rubyipmi::Ipmitool
  class BaseCommand < Rubyipmi::BaseCommand
    def setpass
      super
      @options["f"] = @passfile.path
      @passfile.write @options['P'].to_s
      @passfile.rewind
      @passfile.close
    end

    def max_retry_count
      @max_retry_count ||= Rubyipmi::Ipmitool::ErrorCodes.length
    end

    def makecommand
      args = []
      # need to format the options to ipmitool format
      @options.each do |k, v|
        # must remove from command line as its handled via conf file
        next if k == "P"
        next if k == "cmdargs"

        args += ["-#{k}", v]
      end

      # since ipmitool requires commands to be in specific order
      args.concat(command_arguments)

      [cmd] + args.compact
    end

    # Library commands pass cmdargs as an array so each value stays one
    # argument. A string is still split for callers that set cmdargs that way.
    def command_arguments
      cmdargs = options['cmdargs']
      case cmdargs
      when nil, ''
        []
      when Array
        cmdargs.map(&:to_s)
      else
        cmdargs.to_s.split
      end
    end
    private :command_arguments

    # The findfix method acts like a recursive method and applies fixes defined in the errorcodes
    # If a fix is found it is applied to the options hash, and then the last run command is retried
    # until all the fixes are exhausted or a error not defined in the errorcodes is found
    def find_fix(result)
      return unless result

      # The errorcode code hash contains the fix
      begin
        fix = ErrorCodes.search(result)
        @options.merge_notify!(fix)
      rescue StandardError
        raise "Could not find fix for error code: \n#{result}"
      end
    end
  end
end
