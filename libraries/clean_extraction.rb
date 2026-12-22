require 'delegate'
require 'shellwords'

module Ark
  module CleanExtraction
    # Builders that use an explicit destination must also write into the staging directory.
    class StagedResource < SimpleDelegator
      def path
        '.'
      end
    end

    def self.command(path, archive, extractor)
      target = ::File.expand_path(path)
      unless target == path && ::File.dirname(target) != '/' && target != '/'
        raise ArgumentError, 'clean_up_before_unpack requires a dedicated absolute directory'
      end
      if ::File.expand_path(archive).start_with?(target + '/') || !archive.start_with?('/')
        raise ArgumentError, 'use an absolute release_file outside the extraction directory'
      end

      # The execute resource runs in the destination. Keep its contents until
      # the extraction succeeds, then remove entries absent from the archive.
      <<~SH
        [ ! -L #{Shellwords.escape(target)} ] && [ . -ef #{Shellwords.escape(target)} ] || exit 1
        target=$(pwd -P) || exit 1
        case "$target" in /*/*) ;; *) exit 1 ;; esac
        stage=$(mktemp -d "$target/../.ark.XXXXXXXX") || exit 1
        trap 'rm -rf "$stage"' EXIT
        (
          cd "$stage" || exit 1
          #{extractor}
        ) && rsync -rlt --delete "$stage"/ ./
      SH
    end
  end
end
