# Follow The Tune

Läs [DESIGN.md](DESIGN.md) innan du ändrar eller lägger till något i gränssnittet och följ den.
Krav och beslut om funktioner finns i [KRAV.md](KRAV.md).

- Texten i koden och i commit-meddelanden är på svenska. Appen översätts med `Localizable.xcstrings`, se DESIGN.md.
- Appen ska fungera från iOS 17. Använd inte nyare API:er utan versionskontroll.
- `Sources/App/Core` ska förbli plattformsoberoende och testas med `swift test` i `PianoApp.swiftpm`.
- Loggan ändras i `Branding/generate-logo.swift`, inte i de genererade bilderna.
