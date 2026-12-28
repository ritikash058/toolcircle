# ShareTools Monorepo

A Flutter + Supabase monorepo targeting **Android & Web** with 100% shared UI components, theme, models, and backend service layer inside a native **Dart Pub Workspace**.

## Monorepo Structure

```text
share-tools/
  pubspec.yaml                  # Dart Pub Workspace root
  supabase/
    schema.sql                  # Shared Postgres schema, RLS policies, RPCs & Storage bucket
  packages/
    share_tools_core/           # Shared config, constants, models, formatters & SupabaseService
      lib/share_tools_core.dart
      lib/src/{config,constants,models,services,utils}/
    share_tools_ui/             # Shared Material 3 design system & reusable widgets (Android + Web)
      lib/share_tools_ui.dart
      lib/src/{theme,widgets}/
  apps/
    share_tools/                # Main Flutter app (Android + Web)
      android/
      web/
      lib/
        main.dart               # App bootstrap, providers, auth gate
        state/                  # AuthController, ToolsController, RequestsController
        ui/screens/             # Responsive screens using shared widgets
      test/
```

## Features

- **Account & Neighborhood Registration**: Sign up with name, neighborhood, and optional pickup/contact note. Neighborhood names are normalized so `"Maple Heights"` and `"maple heights"` match automatically.
- **Neighborhood-Only Tool Feed**: Supabase Row Level Security (RLS) ensures neighbors only see tools listed in their own neighborhood.
- **Upload Tools with Photos**: Take a photo or pick from gallery/files, add title, description, category, condition, and max borrow duration (1–30 days).
- **Borrow Request & Return Confirmation Workflow**:
  1. Neighbors request an available tool for a limited duration within the owner's max loan window.
  2. Owners **Approve** or **Decline** requests (approving atomically marks the tool borrowed, computes due date, and declines competing pending requests).
  3. Owners tap **Mark Returned / Received** once the tool is physically back to close the loan and make it available again.
- **Responsive Android & Web UI**: Automatically switches between a bottom navigation bar + single-column feed on phones and a side `NavigationRail` + 2–3 column card grid on tablets/desktop browsers — using the exact same widgets from `packages/share_tools_ui`.

## Supabase Setup

1. Create a project at [supabase.com](https://supabase.com).
2. Run [`supabase/schema.sql`](supabase/schema.sql) in the **SQL Editor**.
3. Copy your **Project URL** and **publishable / anon key** from **Project Settings → API**.

## Getting Started

1. Install workspace dependencies from the repo root:

```powershell
flutter pub get
```

2. Add your Supabase credentials to `apps/share_tools/.env` (template in `apps/share_tools/.env.example`):

```env
SUPABASE_URL=https://YOUR_PROJECT.supabase.co
SUPABASE_PUBLISHABLE_KEY=YOUR_KEY
```

*(Both `SUPABASE_PUBLISHABLE_KEY` and `SUPABASE_ANON_KEY` are supported. `.env` is gitignored so your local keys stay private. `--dart-define` flags still work as an alternative for CI/release builds.)*

3. Run on **Android**:

```powershell
cd apps/share_tools
flutter run
```

Or run on **Web (Chrome)**:

```powershell
cd apps/share_tools
flutter run -d chrome
```

*(If `.env` is empty or missing, the app opens a clean setup guide screen instead of crashing.)*

## Checks

From the repo root:

```powershell
flutter analyze
```

From `apps/share_tools`:

```powershell
flutter test
```
