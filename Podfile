# Uncomment the next line to define a global platform for your project
platform :ios, '15.6'

target 'Qabeela' do
  # Comment the next line if you don't want to use dynamic frameworks
  use_frameworks!

  # Pods for Qabeela
  pod 'Wormholy', :configurations => ['Debug']
  pod 'IQKeyboardManagerSwift'
  pod 'Alamofire'
  pod 'Firebase/Messaging'
  pod 'Firebase/Auth'
  pod 'Fabric'
  pod 'Crashlytics'
  pod 'GoogleSignIn'
  pod 'SVPinView'
  pod 'SDWebImage'
  pod 'SkeletonView'
  pod 'lottie-ios'
  pod "SwiftyCam"
  pod 'SideMenu'
  pod 'RealmSwift'

end

post_install do |installer|
    installer.generated_projects.each do |project|
        project.targets.each do |target|
            target.build_configurations.each do |config|
                config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.6'
            end
        end
    end
end
