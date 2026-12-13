require_relative 'checkout'
require_relative 'practice'

def check_policy(policy)
  ok = true
  [:history, :checkout].each do |op|
    [10, 15, 20, 30, 59].each do |t|
      calls = 0
      status = policy.call(op, 200) do
        calls += 1
        Checkout.member_status(t)
      end
      expected = op == :history ? [200, 0] : [Checkout.member_status(t), 1]
      pass = [status, calls] == expected
      puts "#{pass ? 'OK' : 'NG'} #{op} t=#{t} status=#{status} calls=#{calls} expected=#{expected.inspect}"
      ok &&= pass
    end
  end
  ok
end
exit(check_policy(method(:authorize)) ? 0 : 1) if $PROGRAM_NAME == __FILE__
