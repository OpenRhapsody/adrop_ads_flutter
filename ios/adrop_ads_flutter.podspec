#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint adrop_ads_flutter.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'adrop_ads_flutter'
  s.version          = '1.18.0'
  s.summary          = 'Adrop ads'
  s.description      = 'AdropAds flutter plugin that shows ads using native platform views'
  s.homepage         = 'https://openrhapsody.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Open Rhapsody' => 'dev@openrhapsody.com' }
  s.source           = { :path => '.' }
  # Sources live in the SPM layout (adrop_ads_flutter/Sources/adrop_ads_flutter); CocoaPods compiles the same files.
  s.source_files = 'adrop_ads_flutter/Sources/adrop_ads_flutter/**/*.swift'
  s.dependency 'Flutter'
  # Always bump together with the adrop-ads-pod version range in the SPM manifest (adrop_ads_flutter/Package.swift).
  s.dependency 'adrop-ads', '>= 1.18.0', '< 1.19.0'
  # The adrop-ads pods are published to their own spec repo. A Podfile without that
  # source fails with "None of your spec sources contain ..." and no hint, so point to it.
  # Only an already-loaded Podfile is read: Pod::Config#podfile would load it again while
  # React Native autolinking evaluates this podspec from inside the Podfile, recursing forever.
  begin
    adrop_podfile = Pod::Config.instance.instance_variable_get(:@podfile)
    if adrop_podfile
      adrop_canon = ->(url) { url.to_s.downcase.sub(%r{/+\z}, '').sub(/\.git\z/, '') }
      adrop_specs = 'https://github.com/OpenRhapsody/adrop-specs.git'
      adrop_urls = adrop_podfile.sources.map { |url| adrop_canon.call(url) }
      adrop_podfile.dependencies.each do |dependency|
        adrop_urls << adrop_canon.call(dependency.podspec_repo) if dependency.podspec_repo
      end
      unless adrop_urls.include?(adrop_canon.call(adrop_specs))
        Pod::UI.warn "adrop-ads is published to #{adrop_specs}. Add these source lines " \
                     "at the top of your Podfile, then run `pod update adrop-ads` (add `adrop-ads-backfill` if you use it):\n" \
                     "  source '#{adrop_specs}'\n" \
                     "  source 'https://cdn.cocoapods.org/'"
      end
    end
  rescue StandardError
  end
  s.platform = :ios, '13.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
