# Runs blogSearchWines for every dish in dishes.yml with the same parameters
# as _plugins/wine_fetcher.rb and writes the raw answers to results.json, so
# new posts can be checked before they are published. Run by
# .github/workflows/dish-check.yml (push to claude/** branches only).
require 'net/http'
require 'uri'
require 'json'
require 'yaml'

ENDPOINT = 'https://europe-west1-grapemate-f80e3.cloudfunctions.net/blogSearchWines'
market   = ARGV[0] || 'no'
api_key  = ENV.fetch('BLOG_KEY')
dir      = __dir__
dishes   = YAML.load_file(File.join(dir, 'dishes.yml'))

params = if market == 'se'
  { marketId: 'se', priceMin: 100, priceMax: 400, maxResults: 8, skipIntro: true }
else
  { priceMin: 100, priceMax: 500, maxResults: 6 }
end

results = dishes.map do |dish|
  uri  = URI(ENDPOINT)
  http = Net::HTTP.new(uri.host, uri.port)
  http.use_ssl = true
  http.read_timeout = 120
  req = Net::HTTP::Post.new(uri.path)
  req['Content-Type'] = 'application/json'
  req['X-Api-Key'] = api_key
  req.body = JSON.generate(params.merge(dishText: dish))
  begin
    res = http.request(req)
    body = JSON.parse(res.body) rescue { 'raw' => res.body }
    recs = (body['recommendations'] || []).map do |r|
      w = r['wine'] || {}
      { 'score' => r['score'], 'wineType' => r['wineType'], 'name' => w['name'],
        'producer' => w['producer'], 'grape' => w['grape'], 'region' => w['region'],
        'country' => w['country'], 'price' => w['price'], 'code' => w['code'] || w['id'],
        'description' => r['description'] || w['description'] }
    end
    puts "#{dish}: #{body['status'] || body['success']} #{recs.map { |r| format('%.3f', r['score'].to_f) }.join(' ')}"
    { 'dish' => dish, 'http' => res.code, 'success' => body['success'], 'status' => body['status'],
      'questions' => body['questions'], 'introText' => body['introText'],
      'meta' => body['meta']&.slice('homeCountry'), 'sponsored' => body.dig('sponsored', 'wine', 'name'),
      'recommendations' => recs }
  rescue StandardError => e
    { 'dish' => dish, 'error' => "#{e.class}: #{e.message}" }
  end
end

File.write(File.join(dir, 'results.json'), JSON.pretty_generate(results))
