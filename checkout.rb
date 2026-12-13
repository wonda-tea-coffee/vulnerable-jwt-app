# 注文確定前の可否判定。時刻は発行からの秒数で、注文自体は保存しない。
module Checkout
  extend self
  TIMES = [10, 15, 20, 59, 60].freeze

  def member_status(second)
    return 503 if second == 15
    second >= 20 ? 403 : 200
  end

  def issue
    Crypto.issue(Lab::BASE.merge(scope: 'checkout', jti: 'cart-42'), Lab::PRIVATE)
  end

  def decide(mode, second, credential)
    trace = []
    if mode == 'session'
      return [401, {trace: trace}] unless credential == 'sid:demo-id'
    else
      return [401, {trace: trace}] unless Crypto.valid_signature?(credential, Lab::RING)
      claims = Crypto.read(credential.split('.')[1])
      failures = Lab.errors(claims, 'orders', second)
      return [401, {trace: trace, failures: failures}] unless failures.empty?
      return [403, {trace: trace}] unless claims['scope'].split.include?('checkout')
      return [200, {trace: trace}] if mode == 'local'
    end
    result = Lab.call(9100, "/member/#{second}", trace)
    [result['status'], {trace: trace}]
  end

  def replay(mode)
    setup = []
    cookie = mode == 'session'
    credential = cookie ? 'demo-id' : Lab.call(9100, '/checkout-ticket', setup)['token']
    rows = TIMES.map do |t|
      trace = []
      result = Lab.call(9101, "/checkout/#{mode}/#{t}", trace, credential, cookie)
      {second: t, status: result['status'], calls: result['trace'].size,
       http: trace + result['trace'], failures: result['failures']}
    end
    {setup: setup, rows: rows}
  end
end
