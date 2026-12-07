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

      # ipmitool runs getopt on the whole argument vector, and getopt will
      # treat a later field that begins with "-" as another global option.
      # "--" ends option parsing so the subcommand keeps those fields.
      subcommand = options.fetch('cmdargs', '').split
      args << "--" unless subcommand.empty?
      args.concat(subcommand)

      [cmd] + args.compact
    end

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
