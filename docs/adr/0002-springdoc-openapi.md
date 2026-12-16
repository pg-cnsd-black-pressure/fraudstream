# ADR-0002: springdoc-openapi für Swagger

- **Frage:** Wie werden die Endpunkte unter `/swagger-ui.html` sichtbar und testbar, ohne eine eigene Oberfläche zu bauen?
- **Entscheidung:** springdoc-openapi in jedem Dienste-Modul; die verbindliche Schnittstelle bleibt `contracts/openapi.yaml`.
- **Grund:** Swagger UI und OpenAPI-Dokument fast ohne Aufwand; die Analystin kann Fälle direkt im Browser entscheiden (Ersatz für ein Frontend, D25).
- **Alternativen und Preis:** handgepflegte HTML-Oberfläche (Aufwand ohne Cloud-native-Wert); kein Swagger (Professor kann nicht in 5 Minuten ausprobieren). Preis: eine Bibliothek, die zur Spring-Boot-Version passen muss.
- **Status:** Vorschlag — B3/B4, 16.12.2026
