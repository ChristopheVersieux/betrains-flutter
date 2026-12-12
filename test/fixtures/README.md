# Test fixtures

Real iRail responses captured on 2026-12-12 (API v1.4):

| File | Request |
|---|---|
| `conn_direct.json` | `/v1/connections/?from=Mons&to=Tournai&lang=fr&alerts=true&fast=true` |
| `conn_vias.json` | `/v1/connections/?from=Mons&to=Gent-Sint-Pieters&lang=fr&alerts=true&fast=true` |
| `conn_error.json` | `/v1/connections/?from=Mons&to=Nowhereville` (HTTP 404) |
| `liveboard.json` | `/v1/liveboard/?station=Mons&lang=fr&alerts=true&fast=true` |
| `vehicle.json` | `/v1/vehicle/?id=BE.NMBS.IC3832&lang=fr&alerts=true` |
| `composition.json` | `/v1/composition/?id=BE.NMBS.IC3832` |
| `disturbances.json` | `/v1/disturbances/?lang=fr` |

Cases they do not cover (shared alerts, cancellations, missed transfers…) are
built in `test/helpers.dart` (`syntheticConnections()`).
