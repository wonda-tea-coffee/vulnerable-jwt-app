require 'openssl'
require 'base64'
require 'json'
require 'securerandom'

module Crypto
  extend self

  def b(bytes)
    Base64.urlsafe_encode64(bytes, padding: false)
  end

  def read(part)
    JSON.parse(Base64.urlsafe_decode64(part))
  end

  def issue(payload, key, kid = 'a')
    head = {alg: 'RS256', typ: 'JWT', kid: kid}
    data = [head, payload].map { |v| b(JSON.generate(v)) }.join('.')
    data + '.' + b(key.sign('SHA256', data))
  end

  # 教材発行分専用。署名と利用条件は別々に判定する。
  def valid_signature?(jwt, ring)
    h, p, s = jwt.split('.', -1)
    header = read(h)
    return false unless header['alg'] == 'RS256' && header['typ'] == 'JWT'
    key = ring[header['kid']]
    !!(key && key.verify('SHA256', Base64.urlsafe_decode64(s), "#{h}.#{p}"))
  end

  def compare_keys
    message = 'orders:42'
    secret = SecureRandom.random_bytes(32)
    digest = OpenSSL::Digest.hexdigest('SHA256', message)
    mac = OpenSSL::HMAC.hexdigest('SHA256', secret, message)
    result = {sha256: digest, HS256: mac,
              same_secret_valid: OpenSSL.fixed_length_secure_compare(mac, OpenSSL::HMAC.hexdigest('SHA256', secret, message)),
              changed_valid: OpenSSL.fixed_length_secure_compare(mac, OpenSSL::HMAC.hexdigest('SHA256', secret, message + '!'))}
    {'RS256' => OpenSSL::PKey::RSA.generate(2048),
     'ES256' => OpenSSL::PKey::EC.generate('prime256v1')}.each do |name, key|
      public_key = OpenSSL::PKey.read(key.public_to_der)
      sig = key.sign('SHA256', message)
      result[name] = {openssl_bytes: sig.bytesize, private: public_key.private?,
                      valid: public_key.verify('SHA256', sig, message),
                      changed: public_key.verify('SHA256', sig, message + '!')}
    end
    result
  end

  # JWE Compact, direct key management, A256GCM
  def seal(text, key)
    aad = b('{"alg":"dir","enc":"A256GCM","cty":"JWT"}')
    cipher = OpenSSL::Cipher.new('aes-256-gcm')
    cipher.encrypt
    cipher.key = key
    iv = cipher.random_iv
    cipher.auth_data = aad
    bytes = cipher.update(text) + cipher.final
    [aad, '', b(iv), b(bytes), b(cipher.auth_tag)].join('.')
  end

  def unseal(token, key)
    h, _, iv, body, tag = token.split('.')
    cipher = OpenSSL::Cipher.new('aes-256-gcm')
    cipher.decrypt
    cipher.key = key
    cipher.iv = Base64.urlsafe_decode64(iv)
    cipher.auth_tag = Base64.urlsafe_decode64(tag)
    cipher.auth_data = h
    cipher.update(Base64.urlsafe_decode64(body)) + cipher.final
  end
end
