#!/usr/bin/env ruby
# P19/P20 · wires the widget, Live Activity and Watch targets into
# Runner.xcodeproj — everything `docs/qa/ios-widget-setup.md` used to ask a
# human to click through. Run once, on a Mac, from the repo root:
#
#   gem install xcodeproj        # only if the require below fails
#   ruby tool/ios_wire_targets.rb
#
# Optional: DEVELOPMENT_TEAM=ABCDE12345 stamps the signing team on every
# target; otherwise pick the team once in Xcode afterwards.
#
# Idempotent by refusal: if the VanteraWidget target already exists the script
# exits without touching the project.

require 'xcodeproj'

ROOT = File.expand_path('..', __dir__)
proj = Xcodeproj::Project.open(File.join(ROOT, 'ios', 'Runner.xcodeproj'))

if proj.targets.any? { |t| t.name == 'VanteraWidget' }
  puts 'VanteraWidget target already present — nothing to do.'
  exit 0
end

runner = proj.targets.find { |t| t.name == 'Runner' }
raise 'Runner target not found' unless runner

# One entry per flavor; config names end in "-dev" / "-staging" / "-prod".
FLAVOR = {
  'dev' => {
    app_id: 'com.vantera.app.dev',
    group: 'group.com.vantera.app.dev',
    scheme: 'vanteradev',
    display: 'Vantera Dev',
  },
  'staging' => {
    app_id: 'com.vantera.app.staging',
    group: 'group.com.vantera.app.staging',
    scheme: 'vanterastaging',
    display: 'Vantera Staging',
  },
  'prod' => {
    app_id: 'com.vantera.app',
    group: 'group.com.vantera.app',
    scheme: 'vantera',
    display: 'Vantera',
  },
}.freeze

def flavor_of(config_name)
  FLAVOR[config_name.split('-').last]
end

debug_xcconfig = proj.files.find { |f| f.path == 'Flutter/Debug.xcconfig' }
release_xcconfig = proj.files.find { |f| f.path == 'Flutter/Release.xcconfig' }

# `new_target` clones the project's configuration list but also invents plain
# Debug/Release entries no scheme ever selects. Drop those, and give every
# surviving config the flavor settings plus the Flutter xcconfig, which is
# where FLUTTER_BUILD_NAME / FLUTTER_BUILD_NUMBER in the Info.plists resolve.
def wire(target, debug_xcconfig, release_xcconfig)
  list = target.build_configuration_list
  list.build_configurations.reject { |c| flavor_of(c.name) }.each(&:remove_from_project)
  list.default_configuration_name = 'Release-prod'

  list.build_configurations.each do |config|
    flavor = flavor_of(config.name)
    config.base_configuration_reference =
      config.name.start_with?('Debug') ? debug_xcconfig : release_xcconfig
    s = config.build_settings
    s['APP_GROUP_ID'] = flavor[:group]
    s['DEEPLINK_SCHEME'] = flavor[:scheme]
    s['PRODUCT_NAME'] = '$(TARGET_NAME)'
    s['SWIFT_VERSION'] = '5.0'
    s['SKIP_INSTALL'] = 'YES'
    s['DEVELOPMENT_TEAM'] = ENV['DEVELOPMENT_TEAM'] if ENV['DEVELOPMENT_TEAM']
    yield s, flavor
  end
end

def embed(host, product, name, dst = :plug_ins, path = nil)
  phase = host.new_copy_files_build_phase(name)
  phase.symbol_dst_subfolder_spec = dst
  phase.dst_path = path if path
  phase.add_file_reference(product).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
end

# ---- groups and file references -------------------------------------------

runner_group = proj.main_group['Runner']
shared_group = proj.main_group.new_group('VanteraShared', 'VanteraShared')
widget_group = proj.main_group.new_group('VanteraWidget', 'VanteraWidget')
watch_group = proj.main_group.new_group('VanteraWatch', 'VanteraWatch')
fonts_group = proj.main_group.new_group('SurfaceFonts', '../packages/vantera_ui/assets/fonts')

snapshot_ref = shared_group.new_reference('VanteraSnapshot.swift')
attributes_ref = shared_group.new_reference('VanteraActivityAttributes.swift')
widget_main_ref = widget_group.new_reference('VanteraWidget.swift')
watch_store_ref = watch_group.new_reference('WatchStore.swift')
font_refs = %w[JetBrainsMono-Medium.ttf JetBrainsMono-SemiBold.ttf Inter-Regular.ttf]
  .map { |f| fonts_group.new_reference(f) }

# ---- Runner: the app half of the surfaces ---------------------------------

runner.add_file_references(
  %w[SurfaceChannel.swift WatchBridge.swift VanteraIntents.swift]
    .map { |f| runner_group.new_reference(f) } + [snapshot_ref, attributes_ref]
)
runner.build_configurations.each do |config|
  flavor = flavor_of(config.name)
  s = config.build_settings
  s['APP_GROUP_ID'] = flavor[:group]
  s['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
  # Flutter's watch-companion detector substitutes `$(COMPANION_BUNDLE_ID)`
  # from VanteraWatch/Info.plist against the *Runner* target's settings. Absent
  # here the detector misses, flutter passes `-sdk iphonesimulator`, and the
  # watch targets compile as iOS (`accessoryCorner is unavailable in iOS`).
  s['COMPANION_BUNDLE_ID'] = flavor[:app_id]
  s['DEVELOPMENT_TEAM'] = ENV['DEVELOPMENT_TEAM'] if ENV['DEVELOPMENT_TEAM']
end

# ---- VanteraWidget: home screen, Lock Screen, Live Activity ---------------

widget = proj.new_target(:app_extension, 'VanteraWidget', :ios, '16.0')
widget.add_file_references(
  %w[VanteraLiveActivity.swift VanteraWidgetBundle.swift]
    .map { |f| widget_group.new_reference(f) } +
    [widget_main_ref, snapshot_ref, attributes_ref]
)
widget.add_resources(font_refs)
wire(widget, debug_xcconfig, release_xcconfig) do |s, flavor|
  s['PRODUCT_BUNDLE_IDENTIFIER'] = "#{flavor[:app_id]}.VanteraWidget"
  s['INFOPLIST_FILE'] = 'VanteraWidget/Info.plist'
  s['CODE_SIGN_ENTITLEMENTS'] = 'VanteraWidget/VanteraWidget.entitlements'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
end
runner.add_dependency(widget)
embed(runner, widget.product_reference, 'Embed Foundation Extensions')

# ---- VanteraWatch: the watch app that feeds the complication --------------

watch = proj.new_target(:application, 'VanteraWatch', :watchos, '9.0')
watch.add_file_references([
  watch_group.new_reference('VanteraWatchApp.swift'), watch_store_ref, snapshot_ref
])
wire(watch, debug_xcconfig, release_xcconfig) do |s, flavor|
  s['PRODUCT_BUNDLE_IDENTIFIER'] = "#{flavor[:app_id]}.watchkitapp"
  s['INFOPLIST_FILE'] = 'VanteraWatch/Info.plist'
  s['CODE_SIGN_ENTITLEMENTS'] = 'VanteraWatch/VanteraWatch.entitlements'
  s['COMPANION_BUNDLE_ID'] = flavor[:app_id]
  s['BUNDLE_DISPLAY_NAME'] = flavor[:display]
  s['TARGETED_DEVICE_FAMILY'] = '4'
end

# ---- VanteraWatchComplication ---------------------------------------------

complication = proj.new_target(:app_extension, 'VanteraWatchComplication', :watchos, '9.0')
complication.add_file_references([
  watch_group.new_reference('VanteraComplication.swift'),
  watch_store_ref, snapshot_ref, widget_main_ref
])
wire(complication, debug_xcconfig, release_xcconfig) do |s, flavor|
  s['PRODUCT_BUNDLE_IDENTIFIER'] = "#{flavor[:app_id]}.watchkitapp.complication"
  s['INFOPLIST_FILE'] = 'VanteraWatch/Complication-Info.plist'
  s['CODE_SIGN_ENTITLEMENTS'] = 'VanteraWatch/VanteraWatch.entitlements'
  s['TARGETED_DEVICE_FAMILY'] = '4'
end
watch.add_dependency(complication)
embed(watch, complication.product_reference, 'Embed Foundation Extensions')

runner.add_dependency(watch)
embed(runner, watch.product_reference, 'Embed Watch Content',
      :products_directory, '$(CONTENTS_FOLDER_PATH)/Watch')

# Thin Binary reads the built Info.plist (vmService Bonjour insertion), while
# Xcode 16's intent-metadata extraction fuses plist processing with the embed
# copies. Thin-ahead-of-embeds closes that triangle into a "Cycle inside
# Runner", so Thin Binary runs last.
thin = runner.build_phases.find { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
if thin
  runner.build_phases.delete(thin)
  runner.build_phases << thin
end

proj.save
puts <<~DONE
  Wired: VanteraWidget, VanteraWatch, VanteraWatchComplication, and the
  Runner-side sources. Still manual, once:
    1. developer.apple.com → Identifiers → App Groups: create
       group.com.vantera.app, .dev and .staging (docs/qa/ios-widget-setup.md §1).
    2. #{ENV['DEVELOPMENT_TEAM'] ? 'Team stamped from DEVELOPMENT_TEAM.' : 'Pick the signing team in Xcode (or re-run with DEVELOPMENT_TEAM=…).'}
  Then: flutter build ios --flavor dev --debug
DONE
