# frozen_string_literal: true

# The small copy of a vertical video's thumbnail, for the listing cards (#187).
#
# scripts/cache_short_thumbs.rb writes assets/images/thumbs/<video id>-270.webp for every post
# whose `thumb:` is YouTube's 1080x1920 `oardefault.jpg`. Here each such post gets
# `thumb_small` (the copy's path) when the file exists; _includes/blog-post.html prefers it to
# `thumb`. A Short synced since the last run of the script has no copy yet and keeps the
# YouTube URL until the weekly image-optimize.yml makes one.

#
# #211: the same for a post whose `image:` is a picture on another site (a project's social card,
# a logo in its repo): scripts/cache_short_thumbs.rb writes assets/images/thumbs/img-<hash>-270.webp
# (the hash is ShortThumbs.image_key of the URL) and the post gets `image_small`. /blog/ showed a
# 98 KB PNG and a 53 KB PNG in ~120px slots, and they took the bandwidth of the LCP image.

require 'digest'

module ShortThumbs
  OAR = %r{\Ahttps://i\.ytimg\.com/vi/([A-Za-z0-9_-]{6,})/oardefault\.jpg\z}.freeze
  WIDTH = 270

  # An external raster image worth a small copy: not YouTube (its hqdefault is already 8 KB),
  # not SVG (vector, already small), not a file of this site.
  def self.external_image?(url)
    url = url.to_s
    url.match?(%r{\Ahttps?://}) && !url.include?('ytimg.com') &&
      !url.match?(%r{\.svg(\?|\z)}i) && !url.match?(%r{\Ahttps?://allan-nava\.github\.io/assets/})
  end

  def self.image_key(url)
    "img-#{Digest::SHA1.hexdigest(url.to_s)[0, 12]}"
  end

  class Generator < Jekyll::Generator
    safe true
    priority :normal

    def generate(site)
      set = 0
      site.posts.docs.each do |post|
        id = post.data['thumb'].to_s[OAR, 1]
        next unless id

        rel = "/assets/images/thumbs/#{id}-#{WIDTH}.webp"
        next unless File.exist?(File.join(site.source, rel))

        post.data['thumb_small'] = rel
        set += 1
      end
      Jekyll.logger.info 'Thumbs:', "#{set} vertical thumbnails served from a #{WIDTH}px copy"

      small = 0
      site.posts.docs.each do |post|
        url = post.data['image']
        next unless ShortThumbs.external_image?(url)

        rel = "/assets/images/thumbs/#{ShortThumbs.image_key(url)}-#{WIDTH}.webp"
        next unless File.exist?(File.join(site.source, rel))

        post.data['image_small'] = rel
        small += 1
      end
      Jekyll.logger.info 'Thumbs:', "#{small} external images served from a #{WIDTH}px copy"
    end
  end
end
