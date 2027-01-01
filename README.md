# OUTPOST ZERO: HAULER & RIG

Symulator inżynieryjny i logistyczny 2D (Hard Sci-Fi / *Cassette Futurism*) tworzony w **Godot 4.8 (GDScript)**.

Wcielasz się w niezależnego inżyniera-przewoźnika operującego w skali Układu Słonecznego: zarządzasz bezwładnością statku i środkiem ciężkości ładunku, diagnozujesz oraz ręcznie naprawiasz awarie na panelach systemów, a także realizujesz kontrakty transportowe między stacjami.

---

## Aktualny stan projektu (Vertical Slice – Fazy 0–4 ukończone)

* **Rdzeń symulacji (`ShipSimulation`):** Autoload z cyklem `0.2 s` obsługujący graf obwodu elektrycznego (`battery_01 -> breaker_01 -> fuse_01 -> pump_01`), kredyty i ekwipunek zapasowych bezpieczników.
* **Panel Rozdzielni (`panel_breaker_box.tscn`):** Interaktywna karta Tactile UI z hebelkiem `breaker_01`, statusem i wymianą bezpiecznika `fuse_01` (zużywa zapas), kontrolką LED, odczytem napięcia oraz proceduralnym dźwiękiem kliknięcia.
* **Statek 2D (`ship_view.tscn`):** Fizyka `RigidBody2D` (Newtonian Lite), dynamiczne przeliczanie masy i środka ciężkości (`center_of_mass`), predykcja toru lotu, Time Warp do `500x` (z automatycznym zrzutem do `1x` przy awarii), 6 klikalnych hotspotów systemów po przybliżeniu (`>= 1.2x`), dolny pasek telemetrii oraz losowe awarie w trakcie lotu.
* **Układ planetarny i kontrakty (`station_dock.gd` + `data/system_map.json`):** 8 planet, 10 stacji, pas asteroid, automatyczne kontrakty A→B z wypłatą kredytów, zakup zapasowych bezpieczników podczas dokowania (`150 CR`) oraz wbudowany edytor mapy (`F2`).

---

## Sterowanie

### Lot i kamera
* `W` / `S` (lub `↑` / `↓`) — ciąg główny / wsteczny
* `A` / `D` (lub `←` / `→`) — obrót (RCS)
* `Spacja` — automatyczne hamowanie (RCS)
* `Kółko myszy` — zoom (przy `>= 1.2x` aktywuje się tryb wnętrza i klikalne hotspoty systemów)
* `Środkowy przycisk myszy (MMB)` — przesuwanie kamery
* `F` — wyśrodkowanie i zablokowanie kamery na statku

### Systemy i narzędzia
* `LPM` (na podświetlonym module przy zoomie `>= 1.2x`) — otwarcie panelu systemu
* `E` — zamknięcie otwartego panelu
* `C` — zmiana slotu ładunku (`BRAK` / `PRZÓD` / `TYŁ LEWO` / `TYŁ PRAWO`) i przeliczenie `CoM`
* `T` — włączenie / wyłączenie linii predykcji toru lotu
* `,` / `.` (lub `[` / `]`) — zmniejszenie / zwiększenie Time Warp (`1x`–`500x`)
* `R` — szybkie tankowanie i reset temperatury (pomocnicze)
* `F2` — tryb edytora mapy (`1` Planeta, `2` Stacja, `3` Asteroida, `LPM` postaw, `PPM` usuń, zapis/odczyt `data/system_map.json`)

---

## Struktura projektu

* `docs/` — dokumentacja ([GDD.md](docs/GDD.md), [TDD.md](docs/TDD.md), [ROADMAP.md](docs/ROADMAP.md))
* `scripts/core/` — `SystemNode`, `ShipSimulation`, `TestCircuit`
* `scripts/panels/` — logika kart UI (m.in. `panel_breaker_box.gd`)
* `scripts/ship/` — fizyka, kamera, HUD i rysowanie statku (`ship_view.gd`)
* `scripts/world/` — układ planetarny, dokowanie, kontrakty i edytor mapy (`station_dock.gd`)
* `scenes/` — sceny `.tscn` (`main.tscn`, `ship/ship_view.tscn`, `panels/panel_breaker_box.tscn`)
* `data/` — dane świata w JSON (`system_map.json`)

---

## Uruchomienie i szybki test z CLI

Projekt działa na **Godot 4.8** (lokalna binarka może znajdować się w katalogu projektu i jest ignorowana przez `.gitignore`).

Test w trybie headless:
```powershell
.\Godot_v4.8-stable_win64.exe --headless --quit-after 2 --path .
```
