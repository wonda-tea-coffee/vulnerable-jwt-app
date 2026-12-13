require 'webrick'
require_relative 'lab'
require_relative 'checkout'

def listener(port, &handler)
  server = WEBrick::HTTPServer.new(Port: port, BindAddress: port == 8787 ? '0.0.0.0' : '127.0.0.1',
    AccessLog: [], Logger: WEBrick::Log.new($stderr, WEBrick::Log::WARN))
  server.mount_proc('/') do |req, res|
    res['Cache-Control'] = 'no-store'
    res['Content-Security-Policy'] = "default-src 'self'; frame-ancestors 'none'; base-uri 'none'"
    res['X-Content-Type-Options'] = 'nosniff'
    res['Content-Type'] = 'application/json; charset=utf-8'
    res.status, result = handler.call(req, res)
    res.body = result.is_a?(String) ? result : JSON.pretty_generate(result)
  end
  server
end

nodes = [listener(9100) { |req, _| Lab.authority(req.path, req['Authorization'].to_s.delete_prefix('Bearer ')) }]
%w[orders billing].each_with_index do |service, i|
  nodes << listener(9101 + i) do |req, _|
    credential = req['Authorization'].to_s.delete_prefix('Bearer ')
    credential = "sid:#{req.cookies.first.value}" if req.cookies.first
    Lab.business(service, req.path, credential)
  end
end
files = %w[measure.rb story.js checkout.rb practice.rb check_practice.rb index.html book.js chapters.js style.css crypto.rb lab.rb server.rb test.rb mobile.rb]
nodes << listener(8787) do |req, res|
  name = req.path == '/' ? 'index.html' : req.path.delete_prefix('/')
  if !%w[127.0.0.1 localhost].include?(req.host) || req.request_method != 'GET'
    [403, {}]
  elsif (match = req.path.match(%r{\A/case/(session|local|checked)\z}))
    [200, Checkout.replay(match[1])]
  elsif files.include?(name)
    mime = {'.js'=>'text/javascript', '.html'=>'text/html', '.css'=>'text/css'}
    res['Content-Type'] = mime.fetch(File.extname(name), 'text/plain') + '; charset=utf-8'
    [200, File.read(name)]
  elsif (m = req.path.match(%r{\A/lab/([1-7])/([01])\z}))
    [200, Lab.run(m[1].to_i, m[2].to_i, req.query.fetch('n', '3').to_i.clamp(1, 8))]
  else
    [404, {}]
  end
end
%w[INT TERM].each { |sig| trap(sig) { nodes.each(&:shutdown) } }
nodes.map { |s| Thread.new { s.start } }.each(&:join)
