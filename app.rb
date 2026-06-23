# frozen_string_literal: true

require 'sinatra'
require 'json'
require 'net/http'
require 'uri'

SERVER = ENV.fetch('SERVER', 'http://localhost:4100')
PLAYER = ENV.fetch('PLAYER') # your secret player id (UUID) — the operator gives you this
PORT   = ENV.fetch('PORT', '4000').to_i
URL    = ENV.fetch('URL', "http://localhost:#{PORT}") # where the server calls you back

set :port, PORT
set :bind, '0.0.0.0'

# ← replace this with your bot's brain.
# Given the table state, return {action: 'bid', bid: n} or {action: 'fold'}.
def decide(state)
  to_call   = state.dig('player', 'to_call')
  big_blind = state.dig('table', 'big_blind')

  return { action: 'bid', bid: 0 }       if to_call.zero?       # check — it's free
  return { action: 'bid', bid: to_call } if to_call <= big_blind # call a cheap bet

  { action: 'fold' }
end

get '/ping' do
  content_type :json
  { id: PLAYER }.to_json
end

post '/action' do
  state = JSON.parse(request.body.read)
  content_type :json
  decide(state).merge(id: PLAYER).to_json
end

# Register at the table once the server is up. The server immediately pings
# URL/ping, so we give Sinatra a moment to start listening first.
Thread.new do
  sleep 1
  Net::HTTP.post(URI("#{SERVER}/api/players/sit"),
                 { id: PLAYER, url: URL }.to_json,
                 'Content-Type' => 'application/json')
  puts "sat at #{SERVER} as #{PLAYER} (url #{URL})"
rescue StandardError => e
  warn "sit failed: #{e.message}"
end
