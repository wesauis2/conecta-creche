#!/usr/bin/env bash
# Worker Spark: poll notifications (fcmStatus=pending) e envia FCM HTTP v1.
#
# Uso:
#   ./sh/run-fcm-push-worker.sh
#   ./sh/run-fcm-push-worker.sh --once
#   ./sh/run-fcm-push-worker.sh --once --dry-run
#
# Credenciais/projeto: .env (FIREBASE_PROJECT_ID) + ADC / service account
# (ver ./sh/firebase-setup.sh).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ -f .env ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
fi

exec dart run tool/fcm_push_worker.dart "$@"
