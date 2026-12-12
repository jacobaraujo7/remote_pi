require 'digest'
require 'fileutils'
require 'open3'
require 'yaml'

def download(url)
  body, status = Open3.capture2(
    'curl', '--fail', '--silent', '--show-error', '--location',
    '--connect-timeout', '10', '--max-time', '30', '--retry', '3', url,
  )
  abort "Failed to fetch #{url}" unless status.success?
  body
end

lock = YAML.safe_load(File.read(ARGV.fetch(0)), permitted_classes: [Symbol])
repo = File.join(ENV.fetch('CP_HOME_DIR'), 'repos', 'trunk')
pod_versions = {}
lock.fetch('PODS').each do |entry|
  dependency = entry.is_a?(Hash) ? entry.keys.first : entry
  match = /\A([\w.+-]+)(?:\/[^ ]+)? \(([\w.+-]+)\)\z/.match(dependency)
  next unless match

  name, version = match.captures
  abort "Conflicting locked versions for #{name}" if pod_versions.key?(name) && pod_versions[name] != version
  pod_versions[name] = version
end

# CocoaPods normally fetches every version in a trunk shard from jsDelivr.
# For this CI build, seed only the locked versions from the official Specs
# repository so installing the existing lockfile does not depend on that CDN.
indices = Hash.new { |shards, key| shards[key] = [] }
pods = lock.fetch('SPEC REPOS', {}).fetch('trunk', [])
pods.sort.each do |name|
  version = pod_versions.fetch(name)
  shard = Digest::MD5.hexdigest(name)[0, 3].chars
  path = File.join('Specs', *shard, name, version, "#{name}.podspec.json")
  spec = download("https://raw.githubusercontent.com/CocoaPods/Specs/master/#{path}")
  abort "Checksum mismatch for #{name} #{version}" unless Digest::SHA1.hexdigest(spec) == lock.fetch('SPEC CHECKSUMS').fetch(name)

  cached = File.join(repo, path)
  FileUtils.mkdir_p(File.dirname(cached))
  File.binwrite(cached, spec)
  indices[shard.join('_')] << "#{name}/#{version}\n"
  puts "Cached #{name} #{version} from Podfile.lock"
end

FileUtils.mkdir_p(File.join(repo, 'Specs'))
metadata = download('https://raw.githubusercontent.com/CocoaPods/cdn.cocoapods.org/gh-pages/CocoaPods-version.yml')
File.binwrite(File.join(repo, 'CocoaPods-version.yml'), metadata)
File.write(File.join(repo, 'all_pods.txt'), pods.sort.join("\n") + "\n")
indices.each do |shard, entries|
  File.write(File.join(repo, "all_pods_versions_#{shard}.txt"), entries.join)
end
