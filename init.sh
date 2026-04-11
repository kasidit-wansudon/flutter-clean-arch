#!/bin/bash
# init.sh — Scaffold Flutter Clean Architecture project
set -e
echo "Scaffolding flutter-clean-arch..."
mkdir -p lib/core/di
mkdir -p lib/core/network
mkdir -p lib/core/error
mkdir -p lib/core/usecases
mkdir -p lib/features/auth/data/datasources
mkdir -p lib/features/auth/data/models
mkdir -p lib/features/auth/data/repositories
mkdir -p lib/features/auth/domain/entities
mkdir -p lib/features/auth/domain/repositories
mkdir -p lib/features/auth/domain/usecases
mkdir -p lib/features/auth/presentation/bloc
mkdir -p lib/features/auth/presentation/pages
mkdir -p lib/features/auth/presentation/widgets
mkdir -p test/features/auth

cat > pubspec.yaml << 'EOF'
name: flutter_clean_arch
description: Flutter Clean Architecture Template
version: 1.0.0+1

environment:
  sdk: ">=3.4.0 <4.0.0"
  flutter: ">=3.22.0"

dependencies:
  flutter:
    sdk: flutter
  flutter_bloc: ^8.1.6
  get_it: ^7.6.7
  dio: ^5.4.3
  hive_flutter: ^1.1.0
  go_router: ^13.2.5
  freezed_annotation: ^2.4.1
  json_annotation: ^4.9.0
  equatable: ^2.0.5

dev_dependencies:
  flutter_test:
    sdk: flutter
  build_runner: ^2.4.8
  freezed: ^2.4.7
  json_serializable: ^6.8.0
  mocktail: ^1.0.3

flutter:
  uses-material-design: true
EOF

cat > .gitignore << 'EOF'
.dart_tool/
build/
.flutter-plugins
.flutter-plugins-dependencies
.packages
*.iml
.env
EOF

echo "✅ flutter-clean-arch scaffold complete!"
echo "Next: flutter pub get && flutter run"
