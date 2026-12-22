require 'shellwords'

module Ark
  class UnzipCommandBuilder
    def unpack
      if resource.strip_components > 0
        unzip_with_strip_components
      else
        "unzip -q -o #{Shellwords.escape(resource.release_file)} -d #{Shellwords.escape(resource.path)}"
      end
    end

    def dump
      "unzip  -j -q -o #{Shellwords.escape(resource.release_file)} -d #{Shellwords.escape(resource.path)}"
    end

    def cherry_pick
      cmd = "unzip -t #{Shellwords.escape(resource.release_file)} \"*/#{resource.creates}\" ; stat=$? ;"
      cmd += 'if [ $stat -eq 11 ] ; then '
      cmd += "unzip  -j -o #{Shellwords.escape(resource.release_file)} \"#{resource.creates}\" -d #{Shellwords.escape(resource.path)} ;"
      cmd += 'elif [ $stat -ne 0 ] ; then false ;'
      cmd += 'else '
      cmd += "unzip  -j -o #{Shellwords.escape(resource.release_file)} \"*/#{resource.creates}\" -d #{Shellwords.escape(resource.path)} ;"
      cmd += 'fi'
      cmd
    end

    def initialize(resource)
      @resource = resource
    end

    private

    attr_reader :resource

    def unzip_with_strip_components
      strip_dir = '*/' * resource.strip_components
      <<~SH
        tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/ark.XXXXXXXX") || exit 1
        trap 'rm -rf "$tmpdir"' EXIT
        unzip -q -o #{Shellwords.escape(resource.release_file)} -d "$tmpdir" &&
          rsync -a "$tmpdir"/#{strip_dir} #{Shellwords.escape(resource.path)}
      SH
    end
  end
end
