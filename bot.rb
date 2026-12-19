#!/usr/bin/env ruby
# Posts one Slack message per game in config.yaml, e.g. "<url|Wordle 1/5>".

require "json"
require "net/http"
require "optparse"
require "yaml"

POST_MESSAGE_URL = URI("https://slack.com/api/chat.postMessage")

options = { config: "config.yaml", dry_run: false }
OptionParser.new do |opts|
  opts.banner = "Usage: bot.rb [options]"
  opts.on("-c", "--config PATH", "Path to config file (default: config.yaml)") { |v| options[:config] = v }
  opts.on("--dry-run", "Print messages instead of posting") { options[:dry_run] = true }
end.parse!

# Slack mrkdwn requires escaping these three characters in message text.
def escape(text)
  text.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;")
end

def post_message(token, channel, text)
  request = Net::HTTP::Post.new(POST_MESSAGE_URL)
  request["Authorization"] = "Bearer #{token}"
  request["Content-Type"] = "application/json; charset=utf-8"
  request.body = JSON.generate(channel: channel, text: text, unfurl_links: false, unfurl_media: false)

  response = Net::HTTP.start(POST_MESSAGE_URL.host, POST_MESSAGE_URL.port, use_ssl: true) do |http|
    http.request(request)
  end
  # Slack returns HTTP 200 with "ok": false for most API errors.
  body = JSON.parse(response.body)
  raise "Slack API error: #{body["error"]}" unless body["ok"]
end

config = YAML.safe_load_file(options[:config])
channel = config["channel"] or abort "config is missing 'channel'"
games = config["games"]
abort "config has no 'games'" if games.nil? || games.empty?

token = ENV["SLACK_BOT_TOKEN"]
abort "SLACK_BOT_TOKEN is not set" if token.to_s.empty? && !options[:dry_run]

date = Time.now.strftime("%-m/%-d")
failed = false

games.each do |game|
  name, url = game.values_at("name", "url")
  if name.to_s.empty? || url.to_s.empty?
    warn "skipping game without name and url: #{game.inspect}"
    failed = true
    next
  end

  text = "<#{url}|#{escape("#{name} #{date}")}>"
  if options[:dry_run]
    puts "[dry run] #{channel}: #{text}"
    next
  end

  begin
    post_message(token, channel, text)
    puts "posted #{name} #{date}"
  rescue => e
    warn "failed to post #{name}: #{e.message}"
    failed = true
  end
end

exit(failed ? 1 : 0)
