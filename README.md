# OUTPOST ZERO: HAULER & RIG

Symulator inżynieryjny i logistyczny 2D (Hard Sci-Fi / *Cassette Futurism*) tworzony w **Godot 4.8 (GDScript)**.

Wcielasz się w niezależnego inżyniera-przewoźnika operującego w skali Układu Słonecznego: zarządzasz bezwładnością statku i środkiem ciężkości ładunku, diagnozujesz oraz ręcznie naprawiasz awarie na panelach systemów, a także realizujesz kontrakty transportowe między stacjami.

---

## Aktualny stan projektu (Fazy 0–6 ukończone)

* **Rdzeń symulacji (`ShipSimulation`):** Autoload z cyklem `0.2 s` obsługujący graf elektryczny i 6 systemów statku (`reactor_01`, `cooling_01`, `rcs_01`, `life_support_01`, `engine_01` oraz obwód `battery_01 -> breaker_01 -> fuse_01 -> pump_01`), kredyty, zapasowe bezpieczniki, zworki i złom.
* **Karty systemów (Tactile UI):** Dedykowane panele dla rozdzielni (`panel_breaker_box`), chłodzenia (`panel_cooling`), reaktora (`panel_reactor`), RCS (`panel_rcs`), O2 (`panel_life_support`) i silnika (`panel_engine`) z proceduralnym dźwiękiem kliknięcia.
* **Kokpit sterowany myszką (`[K]`):** Panel `panel_cockpit` z przepustnicą ciągu i przyciskami RCS działający równolegle z klawiaturą `WASD`.
* **Diagnostyka i warsztat awaryjny (`[M]`):** Multimetr (`VDC` / `CIĄGŁOŚĆ`) z 8 sondami pomiarowymi, zworka mostkująca spalony bezpiecznik (z dodatkowym ryzykiem przegrzania) oraz crafting prowizorycznych bezpieczników, zworek i łat ze złomu.
* **Statek 2D (`ship_view.tscn`):** Fizyka `RigidBody2D` (Newtonian Lite), dynamiczny `center_of_mass`, predykcja toru lotu, Time Warp do `500x` (automatyczny zrzut do `1x` przy awarii), 6 klikalnych hotspotów po przybliżeniu (`>= 1.2x`), dolny pasek telemetrii i losowe awarie.
* **Układ planetarny i kontrakty (`station_dock.gd` + `data/system_map.json`):** 8 planet, 10 stacji, pas asteroid, kontrakty A→B, zakup bezpieczników (`150 CR`) i złomu (`60 CR`) na stacji oraz edytor mapy (`F2`).

---

## Sterowanie

### Lot i kamera
* `W` / `S` (lub `↑` / `↓`) — ciąg główny / wsteczny
* `A` / `D` (lub `←` / `→`) — obrót (RCS)
* `Spacja` — automatyczne hamowanie (RCS)
* `Kółko myszy` — zoom (przy `>= 1.2x` aktywuje się tryb wnętrza i klikalne hotspoty systemów)
* `Środkowy przycisk myszy (MMB)` — przesuwanie kamery
* `F` — wyśrodkowanie i zablokowanie kamery na statku

### Panele, systemy i narzędzia
* `LPM` (na podświetlonym module przy zoomie `>= 1.2x`) — otwarcie karty systemu
* `K` — otwarcie/zamknięcie karty kokpitu (sterowanie lotem myszką)
* `M` — otwarcie/zamknięcie multimetru i warsztatu awaryjnego
* `E` — zamknięcie otwartego panelu
* `C` — zmiana slotu ładunku (`BRAK` / `PRZÓD` / `TYŁ LEWO` / `TYŁ PRAWO`) i przeliczenie `CoM`
* `T` — włączenie / wyłączenie linii predykcji toru lotu
* `,` / `.` (lub `[` / `]`) — zmniejszenie / zwiększenie Time Warp (`1x`–`500x`)
* `R` — szybkie tankowanie i reset systemów (pomocnicze)
* `F2` — tryb edytora mapy (`1` Planeta, `2` Stacja, `3` Asteroida, `LPM` postaw, `PPM` usuń, zapis/odczyt `data/system_map.json`)

---

## Dokumentacja i struktura projektu

* [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — pełna mapa plików i odpowiedzialności skryptów/scen
* [docs/ROADMAP.md](docs/ROADMAP.md) — fazy rozwoju i log zmian
* [docs/GDD.md](docs/GDD.md) & [docs/TDD.md](docs/TDD.md) — dokumentacja projektowa i techniczna

---

## Uruchomienie i szybki test z CLI

Projekt działa na **Godot 4.8** (lokalna binarka może znajdować się w katalogu projektu i jest ignorowana przez `.gitignore`).

```powershell
.\Godot_v4.8-stable_win64.exe --headless --quit-after 2 --path .
```
