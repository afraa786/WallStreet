# WallStreet — Market Intelligence Platform

**Smarter Insights. Better Decisions.**

<img width="1536" height="1024" alt="image" src="https://github.com/user-attachments/assets/91a15418-58e1-4aaf-910b-1eb32957af21" />
<div align="center">


![Java](https://img.shields.io/badge/Java-7C3AED?style=for-the-badge&logo=openjdk&logoColor=white)
![Spring Boot](https://img.shields.io/badge/Spring_Boot-6D28D9?style=for-the-badge&logo=springboot&logoColor=white)
![MongoDB](https://img.shields.io/badge/MongoDB-8B5CF6?style=for-the-badge&logo=mongodb&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-A78BFA?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-7C3AED?style=for-the-badge&logo=dart&logoColor=white)
![Maven](https://img.shields.io/badge/Maven-6D28D9?style=for-the-badge&logo=apachemaven&logoColor=white)

</div>

---

## What it does

WallStreet analyzes **financial news, social sentiment and market data** to deliver real-time insights, sentiment analysis and plain-language explanations, so traders can make faster and more informed decisions.

## Core capabilities

- **Real-time news processing**
- **Social signal analysis**
- **Market data analysis**
- **Decision support** with explanations for traders


## Tech stack

| Layer | Technologies |
|---|---|
| **Backend** (`alphaedge-api`) | Java, Spring Boot, MongoDB, Maven, MapStruct, Caffeine (caching), Lombok |
| **Frontend** (`alphaedge_flutter`) | Flutter, Dart, Riverpod, Dio, GoRouter, fl_chart, Google Fonts, Shared Preferences, Shimmer, Intl |
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/a4e6b946-7d13-4288-9244-98347ab32fcc" />


## Run locally

**Backend**
```bash
cd alphaedge-api
./mvnw spring-boot:run        # CONFIRM: port and env vars (DB URI, API keys)
```

**Frontend**
```bash
cd alphaedge_flutter
flutter pub get
flutter run                   # CONFIRM: set the API base URL
```

## Example API call

```bash
curl http://localhost:8080/api/insights   # CONFIRM: real endpoint
```

## Releases

Latest: **v1.3.0**. See the [Releases](../../releases) page for the changelog.
[Live Link](https://wall-street-pi.vercel.app/)

## 👥 Contributors

[@afraa786](https://github.com/afraa786) · [@KaifKazmi0](https://github.com/KaifKazmi0)

---

<div align="center">
Built by <a href="https://afraa-shaikh.vercel.app">Afraa Shaikh</a> · <a href="https://www.linkedin.com/in/shaikh-afraa/">LinkedIn</a>
</div>
