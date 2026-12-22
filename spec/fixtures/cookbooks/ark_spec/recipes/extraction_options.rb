ark 'test_custom' do
  url 'https://example.org/software.bin'
  extension 'bin'
  path '/opt/test custom'
  environment 'LANG' => 'C'
  extract_command 'tool "$ARK_ARCHIVE"'
  clean_up_before_unpack true
  only_make_install true
  action :install_with_make
end
