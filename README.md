# Malaysia News Hub

A Flutter news reader app that shows articles about Malaysia using [NewsAPI](https://newsapi.org).

## Features

- News list with thumbnail, title and short description
- Keyword search
- Infinite scrolling (10 articles per page)
- Light and dark mode
- Local caching of the latest first page
- Article detail screen

## Built With

- Flutter and Dart
- [http](https://pub.dev/packages/http) for API requests
- [cached_network_image](https://pub.dev/packages/cached_network_image) for image caching
- [shared_preferences](https://pub.dev/packages/shared_preferences) for local storage

## Project Structure

```
lib/
├── main.dart               # Screens, theme, pagination and caching
├── article.dart            # Article model
└── news_api_service.dart   # NewsAPI requests
```

## Getting Started

1. Get an API key from [newsapi.org](https://newsapi.org/register).
2. Clone this repository and open the project folder.
3. Install the packages:

   ```
   flutter pub get
   ```

4. Run the app with your key:

   ```
   flutter run --dart-define=NEWS_API_KEY=your_key
   ```