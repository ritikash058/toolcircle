#!/usr/bin/env bash
set -e

# 1. Install Flutter stable
if [ ! -d "$HOME/flutter" ]; then
  git clone https://github.com/flutter/flutter.git --depth 1 -b stable "$HOME/flutter"
fi
export PATH="$PATH:$HOME/flutter/bin"

# 2. Generate .env asset from Vercel env vars
cat <<EOF > apps/share_tools/.env
SUPABASE_URL=${SUPABASE_URL}
SUPABASE_PUBLISHABLE_KEY=${SUPABASE_PUBLISHABLE_KEY}
EOF

# 3. Resolve workspace & build web release
flutter pub get
cd apps/share_tools
flutter build web --release