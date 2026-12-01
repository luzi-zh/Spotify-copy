platform :ios, '15.0'
inhibit_all_warnings!
use_modular_headers!

target 'Spotify' do
  pod 'Masonry'
  pod 'SDWebImage'
  pod 'YYModel'
  pod 'WCDB.objc'
  pod 'AFNetworking', '~> 4.0'

  target 'SpotifyTests' do
    inherit! :search_paths
  end
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
    end

    if target.name == 'AFNetworking'
      target.source_build_phase.files.each do |file|
        file_path = file.file_ref.real_path.to_s
        next unless file_path.end_with?('.m', '.h') && File.exist?(file_path)

        content = File.read(file_path)
        if content.include?('#import <netinet6/in6.h>')
          new_content = content.gsub(/#import\s+<netinet6\/in6\.h>\s*\n/, '')
          File.write(file_path, new_content)
        end
      end
    end
  end
end
