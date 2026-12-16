# ADR-0001: Flyway für Schema-Migrationen im query-service

- **Frage:** Wie entstehen die Tabellen `payment_status` und `fraud_cases` reproduzierbar – auch bei mehreren Instanzen und nach Replay?
- **Entscheidung:** Flyway mit versionierten SQL-Migrationen im query-service (PostgreSQL).
- **Grund:** Schema als Code, im Pull Request prüfbar, wird beim Start angewandt; PostgreSQL sperrt parallele Migrationen (Advisory Lock), damit skalierende Instanzen sich nicht stören.
- **Alternativen und Preis:** `schema.sql` ohne Versionierung (kein Upgrade-Pfad); manuelle Skripte (nicht reproduzierbar). Preis: eine zusätzliche kleine Bibliothek.
- **Status:** Vorschlag — B2/B4, 16.12.2026
