require_relative 'crypto'
require 'net/http'
require 'uri'

# 1回の観測で完結する架空の世界。時刻は発行からの秒数。
module Lab
  extend self
  PRIVATE = OpenSSL::PKey::RSA.generate(2048)
  NEXT_KEY = OpenSSL::PKey::RSA.generate(2048)
  RING = {'a' => PRIVATE.public_key, 'b' => NEXT_KEY.public_key}
  BASE = {iss: 'school', sub: 'hana', aud: 'orders', iat: 0,
          nbf: 0, exp: 60, jti: 'ticket-1', scope: 'read', role: 'member'}

  def errors(c, service, now)
    failed = []
    failed << 'iss' unless c['iss'] == 'school'
    failed << 'aud' unless Array(c['aud']).include?(service)
    failed << 'exp' unless now < c.fetch('exp')
    failed << 'nbf' unless now >= c.fetch('nbf')
    failed
  end

  def call(port, path, trace, token = nil, cookie = false)
    http = Net::HTTP.new('127.0.0.1', port, nil)
    http.read_timeout = 4
    headers = token ? {'Authorization' => "Bearer #{token}"} : {}
    headers = {'Cookie' => "sid=#{token}"} if cookie
    res = http.get(path, headers)
    trace << "GET :#{port}#{path} → #{res.code}"
    JSON.parse(res.body).merge('status' => res.code.to_i)
  end

  def authority(path, credential)
    return [200, {token: Checkout.issue}] if path == '/checkout-ticket'
    if path.start_with?('/member/')
      return [Checkout.member_status(path.split('/').last.to_i), {sub: 'hana'}]
    end
    case path
    when '/issue'
      [200, {token: Crypto.issue(BASE, PRIVATE)}]
    when '/lookup/session', '/lookup/opaque'
      expected = path.end_with?('session') ? 'sid:demo-id' : 'demo-id'
      credential == expected ? [200, {active: true}] : [401, {active: false}]
    else
      [503, {active: false}]
    end
  end

  def business(service, path, bearer)
    if service == 'orders' && path.start_with?('/checkout/')
      _, _, policy, time = path.split('/')
      return Checkout.decide(policy, time.to_i, bearer)
    end
    mode, state = path.delete_prefix('/').split('/')
    trace = []
    if mode == 'jwt'
      signed = Crypto.valid_signature?(bearer, RING)
      failed = signed ? errors(Crypto.read(bearer.split('.')[1]), service, 10) : ['signature']
      [failed.empty? ? 200 : 401, {signature: signed, rejected: failed, trace: trace}]
    else
      info = call(9100, "/#{state}/#{mode}", trace, bearer)
      [info['status'], {trace: trace}]
    end
  end

  def availability(down, count, jwt, trace)
    state = down ? 'offline' : 'lookup'
    modes = %w[session opaque jwt].to_h do |mode|
      replies = Array.new(count) do
        call(9101, "/#{mode}/#{state}", trace, mode == 'jwt' ? jwt : 'demo-id', mode == 'session')
      end
      [mode, {transport: mode == 'session' ? 'Cookie: sid=demo-id' : 'Authorization: Bearer …', lookups: replies.sum { |r| r['trace'].size }, replies: replies}]
    end
    {trace: trace, modes: modes}
  end

  def run(ch, variant, n)
    trace = []
    jwt = call(9100, '/issue', trace)['token'] if [1, 2, 4, 5, 6].include?(ch)
    case ch
    when 1
      jwt = Crypto.issue(BASE.merge(email: 'hana@example.invalid'), PRIVATE) if variant == 0
      h, p, s = jwt.split('.')
      {jwt: jwt, header: Crypto.read(h), payload: Crypto.read(p),
       signature_bytes: Base64.urlsafe_decode64(s).size, valid: Crypto.valid_signature?(jwt, RING)}
    when 2
      # 初回発行は共通。問い合わせ数には含めない。
      availability(variant == 1, n, jwt, trace)
    when 3
      Crypto.compare_keys.merge(verifier: variant.zero? ? 'shared secret' : 'public only',
                                can_issue: variant.zero?)
    when 4
      p = jwt.split('.')[1]
      target = variant.zero? ? 9101 : 9102
      response = call(target, '/jwt/lookup', trace, jwt)
      {trace: trace, claims: Crypto.read(p), api: response,
       signature_only_model: response['signature'], write_allowed: response['status'] == 200 && Crypto.read(p)['scope'].split.include?('write'),
       boundary: [0, 59, 60].to_h { |t| [t, errors(Crypto.read(p), 'orders', t)] }}
    when 5
      fresh = Crypto.issue(BASE, NEXT_KEY, 'b')
      ring = variant.zero? ? RING.slice('a') : RING
      {trusted: ring.keys, old: Crypto.valid_signature?(jwt, ring),
       new: Crypto.valid_signature?(fresh, ring), after_retirement: Crypto.valid_signature?(jwt, RING.slice('b')),
       jwks: {keys: ring.map { |id, k| {kty: 'RSA', kid: id, alg: 'RS256', use: 'sig',
                n: Crypto.b(k.n.to_s(2)), e: Crypto.b(k.e.to_s(2))} }},
       policy: ['none', 'HS256', 'RS256'].to_h { |alg| [alg, alg == 'RS256' ? 'check RSA signature' : 'reject'] }}
    when 6
      p = jwt.split('.')[1]
      revoked = variant == 1 ? ['ticket-1'] : []
      c = Crypto.read(p)
      signed = Crypto.valid_signature?(jwt, RING)
      {client_copy: 'deleted', signature: signed, revoked: revoked,
       other_copy: [10, 59, 60].to_h { |t| [t, signed && errors(c, 'orders', t).empty? && !revoked.include?(c['jti'])] }}
    when 7
      inner = Crypto.issue(BASE.merge(risk: 'review'), PRIVATE)
      key = SecureRandom.random_bytes(32)
      wire = variant.zero? ? inner : Crypto.seal(inner, key)
      opened = variant.zero? ? wire : Crypto.unseal(wire, key)
      {wire: wire, segments: wire.split('.').size,
       relay: variant.zero? ? Crypto.read(wire.split('.')[1]) : Crypto.read(wire.split('.')[0]),
       recipient: Crypto.read(opened.split('.')[1]), signed: Crypto.valid_signature?(opened, RING),
       errors: errors(Crypto.read(opened.split('.')[1]), 'orders', 10)}
    end
  end
end
