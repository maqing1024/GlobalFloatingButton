#
# Be sure to run `pod lib lint GlobalFloatingButton.podspec' to ensure this is a
# valid spec before submitting.
#
# Any lines starting with a # are optional, but their use is encouraged
# To learn more about a Podspec see https://guides.cocoapods.org/syntax/podspec.html
#

Pod::Spec.new do |s|
  s.name             = 'GlobalFloatingButton'
  s.version          = '0.1.1'
  s.summary          = 'A customizable global floating button for iOS.'

  s.description      = <<-DESC
A global floating button that can appear above all views and trigger customizable actions.
  DESC

  s.homepage         = 'https://github.com/maqing1024/GlobalFloatingButton'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'maqing1024' => '13016485084@163.com' }
  s.source           = { :git => 'https://github.com/maqing1024/GlobalFloatingButton.git', :tag => s.version.to_s }

  s.ios.deployment_target = '10.0'
  s.swift_versions = ['5.0', '5.5', '5.9']
  s.source_files = 'GlobalFloatingButton/Classes/**/*'
end
