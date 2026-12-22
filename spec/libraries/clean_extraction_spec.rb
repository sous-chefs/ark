require 'spec_helper'
require './libraries/default'
require 'tmpdir'

describe Ark::CleanExtraction do
  around do |example|
    Dir.mktmpdir do |root|
      @target = File.join(root, 'software dir')
      Dir.mkdir(@target)
      File.write(File.join(@target, '.stale'), 'old')
      example.run
    end
  end

  it 'replaces old content only after a successful extraction' do
    command = described_class.command(@target, '/cache/archive', 'echo new > current')
    expect(system(command, chdir: @target)).to be true
    expect(Dir.children(@target)).to eq(['current'])
    expect(Dir.children(File.dirname(@target))).to eq(['software dir'])
  end

  it 'stages the built-in ZIP extractor in the empty working directory' do
    archive = File.expand_path('files/default/foo.zip')
    resource = double(release_file: archive, path: @target, strip_components: 0)
    staged = described_class::StagedResource.new(resource)
    command = described_class.command(@target, archive, Ark::UnzipCommandBuilder.new(staged).unpack)
    expect(system(command, chdir: @target)).to be true
    expect(File).to exist(File.join(@target, 'foo_sub/bin/do_foo'))
    expect(File).not_to exist(File.join(@target, '.stale'))
  end

  it 'keeps old content and removes staging files on failure' do
    command = described_class.command(@target, '/cache/archive', 'exit 1')
    expect(system(command, chdir: @target)).to be false
    expect(Dir.children(@target)).to eq(['.stale'])
    expect(Dir.children(File.dirname(@target))).to eq(['software dir'])
  end

  it 'refuses a directory replaced by a symlink before execution' do
    command = described_class.command(@target, '/cache/archive', 'echo new > current')
    linked = @target + '-linked'
    File.rename(@target, linked)
    File.symlink(linked, @target)
    expect(system(command, chdir: @target)).to be false
    expect(Dir.children(linked)).to eq(['.stale'])
  end

  it 'preserves execute permission on new binaries' do
    command = described_class.command(@target, '/cache/archive', 'touch binary && chmod 755 binary')
    expect(system(command, chdir: @target)).to be true
    expect(File.executable?(File.join(@target, 'binary'))).to be true
  end

  it 'refuses root and in-place archive caches' do
    expect { described_class.command('/', '/cache/archive', 'true') }.to raise_error(ArgumentError)
    expect { described_class.command(@target, File.join(@target, 'archive'), 'true') }.to raise_error(ArgumentError)
  end
end
