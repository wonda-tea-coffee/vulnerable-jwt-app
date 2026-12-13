# 端末の鍵利用ポリシーを考えるためのモデル。実機の保護機能はない。
require_relative 'crypto'

class Device
  def initialize
    @key = OpenSSL::PKey::RSA.generate(2048)
  end

  def public_key
    @key.public_key
  end

  def sign(data, authenticated:)
    return :denied unless authenticated
    @key.sign('SHA256', data)
  end
end

if $PROGRAM_NAME == __FILE__
  device = Device.new
  challenge = SecureRandom.hex
  [false, true].each do |state|
    proof = device.sign(challenge, authenticated: state)
    puts "authenticated=#{state}"
    if proof == :denied
      puts 'denied'
    else
      puts device.public_key.verify('SHA256', proof, challenge)
      puts device.public_key.verify('SHA256', proof, 'different')
    end
  end
end
