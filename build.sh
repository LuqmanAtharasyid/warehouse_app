#!/bin/bash
set -e

echo "==> Setting up environment variables..."
cat <<EOF > .env
SUPABASE_URL=${SUPABASE_URL}
SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY}
GOOGLE_WEB_CLIENT_ID=${GOOGLE_WEB_CLIENT_ID}
EOF

echo "==> Installing Flutter SDK (stable)..."
if [ ! -d "flutter" ]; then
  git clone https://github.com/flutter/flutter.git -b stable --depth 1
fi

export PATH="$(pwd)/flutter/bin:$PATH"

echo "==> Checking Flutter version..."
flutter --version

echo "==> Getting packages..."
flutter pub get

echo "==> Building Flutter Web..."
flutter build web --release

echo "==> Copying .env into build/web/assets/ if needed..."
mkdir -p build/web/assets
cp .env build/web/assets/.env || true

echo "==> Flutter Web build completed successfully!"
