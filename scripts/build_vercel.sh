#!/bin/bash
set -e

if [ ! -d /tmp/flutter ]; then
  git clone https://github.com/flutter/flutter.git --depth 1 --branch stable /tmp/flutter
fi

export PATH="/tmp/flutter/bin:$PATH"

flutter --version
flutter pub get
flutter build web --release \
  --dart-define=SUPABASE_URL="${SUPABASE_URL:-}" \
  --dart-define=SUPABASE_ANON_KEY="${SUPABASE_ANON_KEY:-}"
