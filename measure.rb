# 第2章。1要求につき1回の照会を行う。実行は book コンテナ内から。
require_relative 'lab'

def measure(state, count)
  trace = []
  statuses = Array.new(count) do
    # TODO: :9101 の /session/通常または障害 に Cookie 付きで GET する。
    # Lab.call の最後の引数を true にすると Cookie で送信できる。
    # trace には外側の通信が残る。内側は reply['trace'] にある。
    nil
  end
  [statuses, trace]
end

if $PROGRAM_NAME == __FILE__
  ok = true
  {'lookup' => 200, 'offline' => 503}.each do |state, code|
    [1, 5].each do |count|
      statuses, trace = measure(state, count)
      puts trace
      pass = statuses == [code] * count &&
             trace.count { |s| s.include?(':9101/') } == count &&
             trace.count { |s| s.include?(':9100/') } == count
      puts "#{pass ? 'OK' : 'NG'} #{state} n=#{count} statuses=#{statuses.inspect}"
      ok &&= pass
    end
  end
  exit(ok ? 0 : 1)
end
