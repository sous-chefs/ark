require 'spec_helper'

describe_resource 'ark' do
  let(:example_recipe) { 'ark_spec::extraction_options' }

  it 'runs the custom extractor only on notification and skips the separate make step' do
    unpack = chef_run.execute('unpack /var/chef/cache/test_custom-1.bin')
    expect(unpack.action).to eq([:nothing])
    expect(unpack.environment).to include('ARK_ARCHIVE' => '/var/chef/cache/test_custom-1.bin', 'LANG' => 'C')
    expect(unpack.command).to include('tool "$ARK_ARCHIVE"', 'rsync')
    expect(unpack).not_to notify('execute[make /opt/test custom]')
    expect(unpack).to notify('execute[make install /opt/test custom]')
  end
end
