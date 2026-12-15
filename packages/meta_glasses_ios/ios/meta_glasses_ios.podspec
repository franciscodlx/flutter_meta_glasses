# CocoaPods path (apps that do not use Swift Package Manager).
#
# Meta ships the toolkit as dynamic xcframeworks. Linked through spm_dependency they are never
# embedded in the app (dyld: "Library not loaded @rpath/MWDATCamera", found in ar-spike); vendored,
# CocoaPods' "[CP] Embed Pods Frameworks" phase copies and signs them. They are Meta's binaries, so
# they are downloaded on `pod install` instead of shipping inside the pub package.
META_FRAMEWORKS = %w[MWDATCore MWDATCamera MWDATMockDevice]
frameworks_dir = File.join(__dir__, 'Frameworks')
sdk_version = ENV['META_DAT_SDK_VERSION'] || '1.1.0'
missing = META_FRAMEWORKS.reject { |f| File.directory?(File.join(frameworks_dir, "#{f}.xcframework")) }
version_file = File.join(frameworks_dir, 'VERSION')
stale = File.exist?(version_file) && File.read(version_file).strip != sdk_version
if !missing.empty? || stale
  script = File.join(__dir__, '..', 'scripts', 'fetch-sdk.sh')
  unless system({ 'SDK_VERSION' => sdk_version }, 'bash', script)
    raise "meta_glasses_ios: could not download Meta Wearables DAT #{sdk_version}. Run #{script} by hand."
  end
end

Pod::Spec.new do |s|
  s.name             = 'meta_glasses_ios'
  s.version          = '0.1.0'
  s.summary          = 'iOS implementation of meta_glasses.'
  s.description      = 'Ray-Ban Meta glasses over Meta Wearables Device Access Toolkit 1.1.0.'
  s.homepage         = 'https://github.com/franciscodlx/flutter_meta_glasses'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Francisco' => 'https://github.com/franciscodlx' }
  s.source           = { :path => '.' }
  s.source_files     = 'meta_glasses_ios/Sources/meta_glasses_ios/**/*.swift'
  s.resource_bundles = {
    'meta_glasses_ios_resources' => ['meta_glasses_ios/Sources/meta_glasses_ios/Resources/*.jpg'],
    'meta_glasses_ios_privacy' => ['meta_glasses_ios/Sources/meta_glasses_ios/PrivacyInfo.xcprivacy'],
  }
  s.vendored_frameworks = META_FRAMEWORKS.map { |f| "Frameworks/#{f}.xcframework" }
  s.frameworks       = 'AVFoundation', 'UIKit'
  s.dependency 'Flutter'
  s.platform = :ios, '17.2'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
