require 'shellwords'

module Ark
  class GeneralOwner
    def initialize(resource)
      @resource = resource
    end

    attr_reader :resource

    def command
      "chown -R #{resource.owner}:#{resource.group} #{Shellwords.escape(resource.path)}"
    end
  end
end
