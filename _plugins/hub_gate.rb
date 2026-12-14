# A hub page (layout: hub) goes live only once at least MIN_LIVE_GUIDES of the
# guides it links to are published. Guides with a future date are not in
# site.posts (unless the build runs with --future), so a hub can be written
# ahead of its guides: it simply stays out of the build — and out of the
# category pages, the "part of" links on posts and the sitemap — until the
# daily build that publishes its third guide.
module Savino
  class HubGate < Jekyll::Generator
    safe true
    priority :highest

    MIN_LIVE_GUIDES = 3

    def generate(site)
      live = site.posts.docs.map(&:url).to_h { |u| [u, true] }
      site.pages.reject! do |page|
        next false unless page.data['layout'] == 'hub'
        urls = Array(page.data['sections']).flat_map { |s| Array(s && s['posts']) }.uniq
        count = urls.count { |u| live[u] }
        next false if count >= MIN_LIVE_GUIDES
        Jekyll.logger.info 'HubGate:', "#{page.url} held back (#{count}/#{MIN_LIVE_GUIDES} guides published)"
        true
      end
    end
  end
end
