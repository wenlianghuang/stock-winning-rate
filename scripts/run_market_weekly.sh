#!/bin/zsh
# 週五 17:30 後產市場週報。
# 由登入階段的 LaunchAgent 呼叫內建碟副本：
#   ~/Library/LaunchAgents/com.stock.market-weekly.plist
#   ~/.local/bin/run_market_weekly.sh
set -u

export TZ=Asia/Taipei
export PATH="/Users/matthuang/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"

ROOT="/Volumes/T7_SSD/stock-winning-rate"
UV="/Users/matthuang/.local/bin/uv"
LOG_NAME="_weekly.log"
REPO_LOG="${ROOT}/reports/market/${LOG_NAME}"
HOME_LOG_DIR="${HOME}/Library/Logs/stock-winning-rate"
MAX_TRIES=3
RETRY_WAIT_SEC=600   # 上游（TWSE/FinMind）暫時失敗時，10 分鐘後重試

# log 直接寫進 reports/market/（不經 /tmp，避免被系統清掉）；
# 外接碟不可寫入時退回家目錄，確保 job 本身不會因為 log 路徑而無法執行。
if ( : >> "$REPO_LOG" ) 2>/dev/null; then
  LOG="$REPO_LOG"
else
  mkdir -p "$HOME_LOG_DIR"
  LOG="${HOME_LOG_DIR}/${LOG_NAME}"
fi

final_rc=0
{
  echo "===== $(date '+%Y-%m-%d %H:%M:%S %Z') ====="
  echo "log: $LOG"
  if ! cd "$ROOT"; then
    echo "cd failed: $ROOT"
    echo "Volumes:"
    ls -la /Volumes 2>&1 || true
    exit 2
  fi
  attempt=1
  rc=1
  while (( attempt <= MAX_TRIES )); do
    "$UV" run --extra ui --extra stock python main.py market-weekly
    rc=$?
    echo "exit: $rc (attempt ${attempt}/${MAX_TRIES})"
    if (( rc == 0 )); then
      break
    fi
    if (( attempt < MAX_TRIES )); then
      echo "retry in ${RETRY_WAIT_SEC}s"
      sleep "$RETRY_WAIT_SEC"
    fi
    attempt=$((attempt + 1))
  done
  final_rc=$rc
} >> "$LOG" 2>&1

exit "$final_rc"
