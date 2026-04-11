# flutter-clean-arch

Flutter starter template using Clean Architecture principles with BLoC state management, Repository pattern, and GetIt dependency injection.

## Architecture Layers
- **Presentation**: Widgets, BLoC/Cubit, Pages
- **Domain**: Entities, Use Cases, Repository Interfaces
- **Data**: Repository Implementations, Data Sources (Remote/Local), Models

## Features
- Clean Architecture structure enforced
- BLoC/Cubit state management
- GetIt dependency injection
- Dio HTTP client with interceptors
- Hive local storage
- Go Router navigation
- l10n internationalization support

## Tech Stack
- Flutter 3.22+
- Dart 3.4+
- flutter_bloc ^8.1
- get_it ^7.6
- dio ^5.4
- hive_flutter ^1.1
- go_router ^13.0
- freezed + json_serializable

## Database Schema

```sql
CREATE TABLE cache_entries (
  id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  cache_key   VARCHAR(255) NOT NULL UNIQUE,
  data        LONGTEXT NOT NULL,
  expires_at  TIMESTAMP NOT NULL,
  created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE user_sessions (
  id           BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id      BIGINT UNSIGNED NOT NULL,
  access_token VARCHAR(512) NOT NULL,
  refresh_token VARCHAR(512) NOT NULL,
  expires_at   TIMESTAMP NOT NULL,
  device_info  JSON,
  created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

## API Reference

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | /api/v1/auth/login | Authenticate user |
| POST | /api/v1/auth/refresh | Refresh token |
| GET  | /api/v1/users/me | Get current user |
| PUT  | /api/v1/users/me | Update profile |
| GET  | /api/v1/config | Get app remote config |

## Quick Start
```bash
./init.sh
flutter pub get
flutter run
```
