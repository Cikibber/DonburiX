# Kontrak desain DonburiX v1.1

- **surface**: DonburiX Flutter app (Android + web): login, bowl builder, cart/checkout, orders, kitchen display
- **job**: Customer builds one bowl (1 base, 1 protein, 1 sauce, 1 add-on) and checks out in under a minute; staff work a FIFO queue
- **primaryAction**: Builder: 'Tambahkan ke Keranjang'. Kitchen: advance the oldest order
- **hierarchy**: Numbered steps 1-4 then quantity, note, ink total panel, chili primary button
- **tone**: Warm warung: soy-ink on rice paper, one chili action per screen, nori = success, yolk = waiting
- **memorableDetail**: Order numbers (DX-YYYYMMDD-NNN) and the wordmark set as stamped monospace tickets; kitchen cards carry a status colour strip
- **constraints**: No new font or UI package; all existing widget keys kept; Material 3; text wraps at 390 px; app width capped at 720 px on desktop
- **tokens**: apps/mobile/lib/core/theme.dart (Palette, Space, ticketStyle, Notice)
