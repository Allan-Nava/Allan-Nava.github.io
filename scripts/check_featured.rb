#!/usr/bin/env ruby
# frozen_string_literal: true

# Checks _data/featured.yml (#205), the one list behind /about/, the home's Featured projects and
# the GitHub profile README. Each entry must be:
#   - a repo that exists on GitHub, public and not archived (one API call per entry);
#   - outside the `exclude` blocklist of _data/github_sync.yml, which holds the repos that are not
#     Allan's to show;
#   - described, with languages the profile's update-readme.yml has a badge for (BADGES below is
#     its BADGE table: change both together).
# Whether each entry has a project page is validate_posts.rb's job.
#
#   ruby scripts/check_featured.rb            # GITHUB_TOKEN optional locally, set in CI
#   OFFLINE=1 ruby scripts/check_featured.rb  # skip the GitHub API calls
#
# Exit code 1 on any error.

require 'json'
require 'net/http'
require 'yaml'

ROOT = File.expand_path('..', __dir__)
OWNER = 'Allan-Nava'
BADGES = %w[Go Java TypeScript JavaScript Docker CSS].freeze

featured = YAML.safe_load(File.read(File.join(ROOT, '_data', 'featured.yml'), encoding: 'UTF-8')) || []
sync = YAML.safe_load(File.read(File.join(ROOT, '_data', 'github_sync.yml'), encoding: 'UTF-8')) || {}
blocked = Array(sync['exclude']).map { |r| r.to_s.downcase }

errors = []
errors << '_data/featured.yml: the list is empty' if featured.empty?

names = featured.map { |f| f['name'].to_s }
names.group_by(&:downcase).each_value do |same|
  errors << "#{same.first}: listed #{same.size} times" if same.size > 1
end

featured.each do |f|
  name = f['name'].to_s
  if name.empty?
    errors << "an entry has no name: #{f.inspect}"
    next
  end
  errors << "#{name}: in the exclude blocklist of _data/github_sync.yml" if blocked.include?("#{OWNER}/#{name}".downcase)
  errors << "#{name}: no description" if f['description'].to_s.strip.empty?

  langs = Array(f['languages'])
  errors << "#{name}: no languages" if langs.empty?
  (langs - BADGES).each do |lang|
    errors << "#{name}: language #{lang.inspect} has no badge in update-readme.yml (known: #{BADGES.join(', ')})"
  end
  errors << "#{name}: live is not an https URL" if f['live'] && !f['live'].to_s.start_with?('https://')
end

unless ENV['OFFLINE'] == '1'
  token = ENV['GITHUB_TOKEN'].to_s
  Net::HTTP.start('api.github.com', 443, use_ssl: true) do |http|
    names.each do |name|
      req = Net::HTTP::Get.new("/repos/#{OWNER}/#{name}")
      req['Accept'] = 'application/vnd.github+json'
      req['User-Agent'] = 'allan-nava.github.io-checks'
      req['Authorization'] = "Bearer #{token}" unless token.empty?
      res = http.request(req)
      case res.code
      when '200'
        repo = JSON.parse(res.body)
        errors << "#{name}: the repo is private" if repo['private']
        errors << "#{name}: the repo is archived" if repo['archived']
        errors << "#{name}: the repo is a fork" if repo['fork']
      when '404'
        errors << "#{name}: no such repo github.com/#{OWNER}/#{name}"
      else
        errors << "#{name}: GitHub API answered #{res.code}"
      end
    end
  end
end

puts "Checked #{featured.size} featured projects."
errors.each { |e| puts "ERROR #{e}" }
exit(errors.empty? ? 0 : 1)
