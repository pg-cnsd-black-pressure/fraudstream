# ADR-0003: JSON-Schema-Prüfung im Smoketest

- **Frage:** Womit prüft der Smoketest die Ereignisse der Dienste gegen `contracts/schemas/*.v1.json`?
- **Entscheidung:** Java-Bibliothek `networknt/json-schema-validator` (JSON Schema Draft 2020-12), aufgerufen über ein kleines Prüfwerkzeug bzw. einen Test im Build.
- **Grund:** Erkennt Abweichungen von Geldbeträgen, Pflichtfeldern und Ereignisnamen automatisch; bleibt in derselben Werkzeugkette wie der Rest des Monorepos.
- **Alternativen und Preis:** Python-Skript mit `jsonschema` (zweite Werkzeugkette in der CI); Verzicht auf Schemaprüfung (Verträge nur auf Papier). Preis: eine weitere Java-Bibliothek.
- **Status:** Vorschlag — B3/B4, 16.12.2026
