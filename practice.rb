# 課題 2 → 6。初期実装は全操作を中央照会する。
# 呼び出し側は署名、時刻、宛先、操作権限を確認済みとする。
# local は 200。yield は会員照会を実行し 200 / 403 / 503 を返す。
def authorize(operation, local)
  yield
end
