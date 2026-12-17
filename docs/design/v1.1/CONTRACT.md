# Kontrak desain DonburiX v1.1

- **surface**: DonburiX Flutter app (Android + web): login, bowl builder, cart/checkout, orders, kitchen display
- **job**: Customer builds one bowl (base, protein, sauce, add-on; each optional) and checks out in under a minute; staff work a FIFO queue
- **primaryAction**: Builder: 'Tambahkan ke Keranjang'. Kitchen: advance the oldest order
- **hierarchy**: Numbered steps 1-4 then quantity, note, pinned total bar with the chili primary button
- **tone**: Warm warung: soy-ink on rice paper, one chili action per screen, nori = success, yolk = waiting
- **memorableDetail**: Order numbers (DX-YYYYMMDD-NNN) and the wordmark set as stamped monospace tickets; kitchen cards carry a status colour strip
- **constraints**: No new UI package; bundled fonts only (Plus Jakarta Sans, JetBrains Mono, both OFL); all existing widget keys kept; Material 3; text wraps at 390 px; app width capped at 720 px on desktop, 1280 px on the kitchen board
- **tokens**: apps/mobile/lib/core/theme.dart (Palette, Space, ticketStyle, Notice); shared widgets in apps/mobile/lib/core/widgets.dart
