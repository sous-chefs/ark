require 'shellwords'

module Ark
  class TarCommandBuilder
    def unpack
      "#{Shellwords.escape(tar_binary)} #{args} #{Shellwords.escape(resource.release_file)}#{strip_args}"
    end

    def dump
      decoder = { 'gz' => 'gzip', 'bz2' => 'bzip2', 'xz' => 'xz' }[resource.extension]
      return decompress(decoder) if decoder

      "#{Shellwords.escape(tar_binary)} -mxf #{Shellwords.escape(resource.release_file)} -C #{Shellwords.escape(resource.path)}"
    end

    def cherry_pick
      "#{Shellwords.escape(tar_binary)} #{args} #{Shellwords.escape(resource.release_file)} -C #{Shellwords.escape(resource.path)}#{strip_args} #{Shellwords.escape(resource.creates)}"
    end

    def initialize(resource)
      @resource = resource
    end

    private

    attr_reader :resource

    def decompress(decoder)
      destination = ::File.join(resource.path, ::File.basename(resource.name))
      <<~SH
        output=$(mktemp #{Shellwords.escape(destination)}.XXXXXXXX) || exit 1
        trap 'rm -f "$output"' EXIT
        #{decoder} -dc #{Shellwords.escape(resource.release_file)} > "$output" &&
          mv -f "$output" #{Shellwords.escape(destination)}
      SH
    end

    def node
      resource.run_context.node
    end

    def tar_binary
      explicit_tar_binary = resource.tar_binary if resource.respond_to?(:tar_binary)
      @tar_binary ||= explicit_tar_binary || ::Ark::PlatformDefaults.tar_binary(node)
    end

    def args
      case resource.extension
      when /^(tar)$/         then 'xf'
      when /^(tar.gz|tgz)$/  then 'xzf'
      when /^(tar.bz2|tbz)$/ then 'xjf'
      when /^(tar.xz|txz)$/  then 'xJf'
      else raise unsupported_extension
      end
    end

    def strip_args
      resource.strip_components > 0 ? " --strip-components=#{resource.strip_components}" : ''
    end

    def unsupported_extension
      "Don't know how to expand #{resource.url} (extension: #{resource.extension})"
    end
  end
end
