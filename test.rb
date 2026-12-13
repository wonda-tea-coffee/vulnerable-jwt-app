require_relative 'lab'
require_relative 'mobile'

def check(label, ok)
  raise "FAIL: #{label}" unless ok
  puts "PASS #{label}"
end

def pair(ch)
  [0, 1].map do |mode|
    res = Net::HTTP.new('127.0.0.1', 8787, nil).get("/lab/#{ch}/#{mode}?n=5")
    raise res.body unless res.code == '200'
    JSON.parse(res.body)
  end
end

a,b = pair(1)
check('disclosure', a['payload']['email'] && !b['payload']['email'] && a['valid'] && b['valid'])
pair(2).each_with_index do |result, i|
  modes = result['modes'].values
  check("lookups #{i}", modes.map { |m| m['lookups'] } == [5,5,0])
  check("availability #{i}", modes.map { |m| m['replies'].map { |r| r['status'] }.uniq } ==
    (i.zero? ? [[200],[200],[200]] : [[503],[503],[200]]))
end
a,b = pair(3)
check('MAC', a['same_secret_valid'] && !a['changed_valid'])
check('authority', a['can_issue'] && !b['can_issue'] && a['sha256'] == b['sha256'] && a['HS256'] != b['HS256'])
%w[RS256 ES256].each { |k| check(k, b[k].values_at('private','valid','changed') == [false,true,false]) }
a,b = pair(4)
check('audience', a['api']['status'] == 200 && b['api'].values_at('signature','status','rejected') == [true,401,['aud']])
check('expiry', b['boundary']['59'] == [] && b['boundary']['60'] == ['exp'])
check('issuer', Lab.errors(Lab::BASE.transform_keys(&:to_s).merge('iss'=>'other'), 'orders', 0) == ['iss'])
a,b = pair(5)
check('rotation', a['old'] && !a['new'] && b['old'] && b['new'] && !b['after_retirement'])
check('unknown key', !Crypto.valid_signature?(Crypto.issue({}, Lab::PRIVATE, 'z'), Lab::RING))
a,b = pair(6)
check('revocation', a['signature'] && b['signature'] && a['other_copy'].values == [true,true,false] && b['other_copy'].values == [false,false,false])
a,b = pair(7)
check('nested JWT', a['segments'] == 3 && a['relay']['risk'] && b['segments'] == 5 && !b['relay']['risk'] && b['recipient']['risk'] == 'review' && b['signed'])
begin
  Crypto.unseal(b['wire'], SecureRandom.random_bytes(32))
  raise 'wrong key accepted'
rescue OpenSSL::Cipher::CipherError
  puts 'PASS wrong key rejected'
end
d = Device.new
sig = d.sign('a', authenticated: true)
check('mobile', d.sign('a', authenticated: false) == :denied &&
  d.public_key.verify('SHA256', sig, 'a') && !d.public_key.verify('SHA256', sig, 'b'))

require_relative 'checkout'
require_relative 'check_practice'
{
  session: [[200,503,403,403,403], [1,1,1,1,1]],
  local: [[200,200,200,200,401], [0,0,0,0,0]],
  checked: [[200,503,403,403,401], [1,1,1,1,0]]
}.each do |mode, expected|
  rows = JSON.parse(Net::HTTP.get(URI("http://127.0.0.1:8787/case/#{mode}")))['rows']
  check(mode, [rows.map { |r| r['status'] }, rows.map { |r| r['calls'] }] == expected)
end
check('read cannot checkout', Checkout.decide('local', 10, Crypto.issue(Lab::BASE, Lab::PRIVATE)).first == 403)
check('reference policy', check_policy(->(op, local, &lookup) { op == :history ? local : lookup.call }))
