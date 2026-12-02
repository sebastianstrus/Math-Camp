# Minimal App Store Connect API client for things fastlane has no action for (IAP, subscriptions).
require "spaceship"
require "net/http"
require "json"

module ASC
  KEY = { key_id: "XG5J3WW672", issuer_id: "77eb975d-921e-4513-a864-90e604970525",
          filepath: File.expand_path("~/.appstoreconnect/private_keys/AuthKey_XG5J3WW672.p8") }
  APP_ID = "6824310053"

  def self.token
    @token = nil if @token_at && Time.now - @token_at > 600
    @token_at ||= Time.now
    @token ||= Spaceship::ConnectAPI::Token.create(**KEY).text
  end

  def self.request(method, path, body = nil)
    uri = URI("https://api.appstoreconnect.apple.com#{path}")
    req = Net::HTTP.const_get(method.capitalize).new(uri)
    req["Authorization"] = "Bearer #{token}"
    req["Content-Type"] = "application/json"
    req.body = body.to_json if body
    res = Net::HTTP.start(uri.host, uri.port, use_ssl: true) { |h| h.request(req) }
    data = res.body.to_s.empty? ? {} : JSON.parse(res.body)
    raise "#{method.upcase} #{path} -> #{res.code}: #{data['errors']&.map { |e| e['detail'] }&.join('; ')}" unless res.code.start_with?("2")
    data
  end

  def self.get_all(path)
    out = []; url = path
    while url
      d = request(:get, url)
      out.concat(d["data"])
      nxt = d.dig("links", "next")
      url = nxt&.sub("https://api.appstoreconnect.apple.com", "")
    end
    out
  end
end
