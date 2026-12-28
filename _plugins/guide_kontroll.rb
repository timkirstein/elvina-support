# Stoppar produktionsbygget om en sida med produktdata (produkter: i front
# matter) innehåller TODO eller saknar en obligatorisk uppgift. Lokalt varnar den bara.
module Elvina
  GUIDE_FALT = %w[namn typ placering butik pris matt flaskor db zoner url prisdatum].freeze

  def self.guide_fel(post)
    fel = []
    fel << 'sidan innehåller TODO' if post.output.to_s.match?(/\bTODO\b/i)
    (post.site.data[post.data['produkter']] || []).each do |p|
      saknas = GUIDE_FALT.select { |f| p[f].to_s.strip.empty? }
      fel << "#{p['namn']}: saknar #{saknas.join(', ')}" unless saknas.empty?
    end
    fel
  end
end

Jekyll::Hooks.register :posts, :post_render do |post|
  next unless post.data['produkter']

  fel = Elvina.guide_fel(post)
  next if fel.empty?

  text = "#{post.relative_path}: #{fel.join('; ')}"
  raise Jekyll::Errors::FatalException, text if Jekyll.env == 'production'

  Jekyll.logger.warn 'GuideKontroll:', text
end
