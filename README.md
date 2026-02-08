# Radio Device Inventory Management System

מערכת ניהול מלאי מכשירי רדיו עם תמיכה מלאה בעברית RTL

## Features / תכונות

- ✅ Multi-platform: iOS, Android, Windows, macOS, Linux, Web
- ✅ Hebrew RTL native support / תמיכה מלאה בעברית RTL
- ✅ Role-based access control (Admin, Storekeeper, User)
- ✅ Digital signature workflow
- ✅ Photo attachment for device verification
- ✅ QR/Barcode scanning
- ✅ Offline-first with sync capability
- ✅ Real-time notifications
- ✅ Audit trail
- ✅ Reports and analytics

## Tech Stack / סטאק טכנולוגי

- **Framework**: Flutter 3.x
- **State Management**: Riverpod
- **Backend**: Supabase (PostgreSQL, Auth, Storage, Real-time)
- **Architecture**: Clean Architecture with Repository Pattern

## Setup / התקנה

### Prerequisites / דרישות מקדימות

- Flutter SDK 3.0.0 or higher
- Dart SDK 3.0.0 or higher
- Supabase account (free tier available)

### Installation / שלבי התקנה

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd alexandroni_radiovault
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure environment variables**
   - Copy `.env.example` to `.env`
   - Fill in your Supabase credentials from https://app.supabase.com/project/_/settings/api

4. **Set up database**
   - Follow instructions in `skills.md` - **database_schema.md** section
   - Run all SQL commands in your Supabase SQL Editor

5. **Add Hebrew fonts**
   - Download Heebo font from Google Fonts
   - Place font files in `assets/fonts/` directory

6. **Run the app**
   ```bash
   flutter run
   ```

## Project Structure / מבנה הפרויקט

```
lib/
├── core/
│   ├── constants/          # App constants, API configuration
│   ├── theme/              # Hebrew RTL theme
│   ├── utils/              # Helper functions
│   ├── errors/             # Error handling
│   └── localization/       # Hebrew strings
├── data/
│   ├── models/             # Data models
│   ├── repositories/       # Repository implementations
│   ├── datasources/        # Remote (Supabase) & Local data sources
│   └── services/           # External services
├── domain/
│   ├── entities/           # Business entities
│   ├── repositories/       # Repository interfaces
│   └── usecases/           # Business logic
├── presentation/
│   ├── screens/            # UI screens
│   ├── widgets/            # Reusable widgets
│   ├── providers/          # Riverpod providers
│   └── routes/             # Navigation
└── main.dart
```

## Documentation / תיעוד

See `skills.md` for comprehensive implementation guides:
- Database schema
- Supabase setup
- Hebrew RTL implementation
- Transaction workflow
- Authentication flow
- And more...

## License / רישיון

All rights reserved.
