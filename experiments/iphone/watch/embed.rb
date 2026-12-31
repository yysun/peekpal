# Godot recreates this project on export. Keep extension-only settings and
# linker flags separate from the Godot host and its static GDExtension.
require 'xcodeproj'
require 'fileutils'
project = Xcodeproj::Project.open('xcode/PeekPalDemo.xcodeproj')
host = project.targets.fetch(0)
FileUtils.mkdir_p('xcode/Watch')
FileUtils.cp(Dir[File.join(__dir__, '*.{swift,plist}')], 'xcode/Watch')
group = project.new_group('Watch', 'Watch')
shared = group.new_file('Flight.swift')
host.add_file_references([shared, group.new_file('Publisher.swift')])
widget = project.new_target(:app_extension, 'PeekPalActivity', :ios, '16.2')
widget.add_file_references([shared, group.new_file('Widget.swift')])
widget.build_configurations.each do |config|
  app = host.build_configurations.find { |c| c.name == config.name }.build_settings
  app['OTHER_LDFLAGS'] = '$(inherited) -framework Network -framework Security -framework AVFoundation -framework MediaPlayer -Wl,-u,_peekpal_keychain_init -Wl,-export_dynamic'
  config.build_settings.merge!(
    'PRODUCT_NAME' => 'PeekPalActivity',
    'PRODUCT_BUNDLE_IDENTIFIER' => app.fetch('PRODUCT_BUNDLE_IDENTIFIER') + '.activity',
    'DEVELOPMENT_TEAM' => app.fetch('DEVELOPMENT_TEAM'),
    'MARKETING_VERSION' => app.fetch('MARKETING_VERSION'),
    'CURRENT_PROJECT_VERSION' => '1.0.3',
    'CODE_SIGN_STYLE' => 'Automatic', 'SWIFT_VERSION' => '5.0',
    'GENERATE_INFOPLIST_FILE' => 'YES', 'INFOPLIST_FILE' => 'Watch/Info.plist',
    'INFOPLIST_KEY_CFBundleDisplayName' => 'PeekPal',
    'TARGETED_DEVICE_FAMILY' => '1,2', 'OTHER_LDFLAGS' => '',
    'SKIP_INSTALL' => 'YES', 'APPLICATION_EXTENSION_API_ONLY' => 'YES')
end
host.add_dependency(widget)
phase = host.new_copy_files_build_phase('Embed App Extensions')
phase.dst_subfolder_spec = '13'
phase.add_file_reference(widget.product_reference).settings = {'ATTRIBUTES' => ['RemoveHeadersOnCopy']}
project.save
