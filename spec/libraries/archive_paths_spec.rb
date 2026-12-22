require 'spec_helper'
require './libraries/default'
require 'tmpdir'
require 'fileutils'

describe 'Unix archive extraction' do
  around do |example|
    Dir.mktmpdir do |root|
      @root = root
      example.run
    end
  end

  let(:output) { File.join(@root, 'install tree') }
  let(:archive) { File.join(@root, 'release file.zip') }
  let(:resource) { double(release_file: archive, path: output, strip_components: 1) }

  before do
    FileUtils.mkdir(output)
    FileUtils.cp('files/default/foo.zip', archive)
  end

  it 'preserves nested directories after stripping the wrapper and removes temporary files' do
    command = Ark::UnzipCommandBuilder.new(resource).unpack
    expect(system({ 'TMPDIR' => @root }, command)).to be true
    expect(File).to exist(File.join(output, 'bin/do_foo'))
    expect(Dir.children(@root).sort).to eq(['install tree', 'release file.zip'])
  end

  it 'removes the staging directory when extraction fails' do
    File.write(archive, 'invalid')
    command = Ark::UnzipCommandBuilder.new(resource).unpack
    expect(system({ 'TMPDIR' => @root }, command, err: File::NULL)).to be false
    expect(Dir.children(@root).sort).to eq(['install tree', 'release file.zip'])
  end

  it 'retains the entire directory tree with zero strip components' do
    allow(resource).to receive(:strip_components).and_return(0)
    expect(system(Ark::UnzipCommandBuilder.new(resource).unpack)).to be true
    expect(File).to exist(File.join(output, 'foo_sub/bin/do_foo'))
  end

  { 'gz' => 'gzip', 'bz2' => 'bzip2', 'xz' => 'xz' }.each do |extension, binary|
    it "dumps a standalone #{extension} file into the destination" do
      resource = double(release_file: archive, extension: extension, path: output, name: 'my file')
      defaults = Ark::ResourceDefaults.new(double(extension: nil, url: "https://example.org/file.#{extension}?query=true"))
      expect(defaults.extension).to eq(extension)
      expect(system(binary, '-c', 'files/default/foo.zip', out: archive)).to be true
      expect(system(Ark::TarCommandBuilder.new(resource).dump)).to be true
      expect(File.binread(File.join(output, 'my file'))).to eq(File.binread('files/default/foo.zip'))
    end
  end
end
