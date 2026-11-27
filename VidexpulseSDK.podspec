Pod::Spec.new do |s|
  s.name             = 'VidexpulseSDK'
  s.version          = '1.0.0'
  s.summary          = 'Official iOS Push Notification SDK for Videxpulse (APNs & Firebase iOS).'
  s.homepage         = 'https://github.com/muraliwebworld/videxpulse-push-notification-ios-sdk'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'Videxpulse' => 'support@videxpulse.cloud' }
  s.source           = { :git => 'https://github.com/muraliwebworld/videxpulse-push-notification-ios-sdk.git', :tag => s.version.to_s }
  s.ios.deployment_target = '14.0'
  s.swift_version    = '5.9'
  s.source_files     = 'Sources/VidexpulseSDK/**/*.swift'
  s.frameworks       = 'UserNotifications'
end
