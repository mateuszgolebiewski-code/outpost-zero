# OUTPOST ZERO: HAULER & RIG

Symulator inżynieryjny i logistyczny 2D (Hard Sci-Fi / *Cassette Futurism*) tworzony w **Godot 4.8 (GDScript)**.

Wcielasz się w niezależnego inżyniera-przewoźnika operującego w skali Układu Słonecznego: zarządzasz bezwładnością statku i środkiem ciężkości ładunku, diagnozujesz oraz ręcznie naprawiasz awarie na panelach systemów, rozbudowujesz jednostkę i realizujesz kontrakty transportowe między stacjami.

---

## Aktualny stan projektu (Fazy 0–7 ukończone)

* **Rdzeń symulacji (`ShipSimulation`):** Autoload z cyklem `0.2 s` obsługujący graf elektryczny i 6 systemów statku (`reactor_01`, `cooling_01`, `rcs_01`, `life_support_01`, `engine_01` oraz obwód `battery_01 -> breaker_01 -> fuse_01 -> pump_01`), kredyty, zapasy naprawcze, klasy statków i poziomy modułów.
* **Przeciągane okna (Tactile UI, natywne `1920×1080`):** Dedykowane panele dla rozdzielni (`panel_breaker_box`), chłodzenia (`panel_cooling`), reaktora (`panel_reactor`), RCS (`panel_rcs`), O2 (`panel_life_support`), silnika (`panel_engine`), kokpitu (`[K]`), multimetru/warsztatu (`[M]`) i terminala stacji (`[B]`) — wszystkie można otwierać równocześnie, przesuwać myszką i zamykać przyciskiem `×`.
* **Fizyka statku (`ship_view.tscn`):** `RigidBody2D` (Newtonian Lite), dynamiczny `center_of_mass` generujący realny moment obrotowy podczas pracy silnika głównego przy niesymetrycznym załadunku, predykcja toru lotu, Time Warp do `500x` oraz losowe awarie.
* **Progresja, moduły i terminal stacji (`panel_station.tscn` + `station_dock.gd`):** Start małym holownikiem `SKIFF-1`, 4 ulepszane moduły (`ZBIORNIK PALIWA`, `RDZEŃ REAKTORA`, `CHŁODNICA`, `ŁADOWNIA`), zakup większych statków (`HAULER-MK2`, `BEHEMOTH-IX`), tablica zróżnicowanych zleceń z wyborem slotu załadunku oraz sklep serwisowy (bezpieczniki, złom).

---

## Sterowanie

### Lot i kamera
* `W` / `S` (lub `↑` / `↓`) — ciąg główny / wsteczny
* `A` / `D` (lub `←` / `→`) — obrót (RCS)
* `Spacja` — automatyczne hamowanie (RCS)
* `Kółko myszy` — zoom (przy `>= 1.2x` aktywuje się tryb wnętrza i klikalne hotspoty systemów)
* `Środkowy przycisk myszy (MMB)` — przesuwanie kamery
* `F` — wyśrodkowanie i zablokowanie kamery na statku

### Panele, systemy i stacja
* `LPM` (na podświetlonym module przy zoomie `>= 1.2x`) — otwarcie karty systemu
* `K` — otwarcie/zamknięcie karty kokpitu (sterowanie lotem myszką)
* `M` — otwarcie/zamknięcie multimetru i warsztatu awaryjnego
* `B` (po zadokowaniu) — otwarcie/zamknięcie Terminala Stacji (zlecenia, moduły, flota, serwis)
* `E` — zamknięcie otwartych paneli systemowych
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
