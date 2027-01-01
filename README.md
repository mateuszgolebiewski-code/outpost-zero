# OUTPOST ZERO: HAULER & RIG

Symulator inżynieryjny i logistyczny 2D (Hard Sci-Fi / *Cassette Futurism*) tworzony w **Godot 4.8 (GDScript)**.

Wcielasz się w niezależnego inżyniera-przewoźnika operującego w skali Układu Słonecznego: zarządzasz bezwładnością statku i środkiem ciężkości ładunku, diagnozujesz oraz ręcznie naprawiasz awarie na panelach systemów, handlujesz surowcami, automatyzujesz alarmy i rozbudowujesz swoją jednostkę.

---

## Aktualny stan projektu (Fazy 0–9 ukończone — Wczesny Prototyp)

* **System gry (`main_menu.tscn` + `SaveManager`):** Menu Główne (*Nowa Gra*, *Wczytaj Grę*, *Edytor Świata*, *Wyjście*), zapis i odczyt postępów do `user://savegame.json` oraz menu pauzy pod `[ESC]`.

* **Rdzeń symulacji (`ShipSimulation`):** Autoload z cyklem `0.2 s` obsługujący graf elektryczny i systemy statku (`reactor_01`, `cooling_01`, `rcs_01`, `life_support_01`, `engine_01`, `radar_01` oraz obwód `battery_01 -> breaker_01 -> fuse_01 -> pump_01`), kredyty, zapasy naprawcze, klasy statków, poziomy modułów, ładunek handlowy i reguły automatyzacji `IF/THEN`.
* **Przeciągane okna (Tactile UI, natywne `1920×1080`):** Dedykowane panele dla rozdzielni, chłodzenia, reaktora, RCS, O2, silnika, radaru, kokpitu (`[K]`), multimetru/warsztatu (`[M]`), automatyzacji (`[U]`) i terminala stacji (`[B]`) — wszystkie można otwierać równocześnie, przesuwać myszką i zamykać przyciskiem `×`.
* **Radar i ruch NPC (`panel_radar.tscn` + `npc_traffic.gd`):** Zasięg radaru zależny od zasilania, wzmocnienia i ulepszenia anteny; 8 statków NPC kursujących między stacjami, widocznych na mapie i liście kontaktów w zasięgu radaru.
* **Giełda i Terminal Stacji (`panel_station.tscn` + `market_system.gd`):** Tablica zleceń, wykresy cen 4 surowców (`H2`, `MET`, `ELC`, `PRT`) z kupnem/sprzedażą, ulepszenia 5 modułów, progresja klas statków (`SKIFF-1` -> `HAULER-MK2` -> `BEHEMOTH-IX`) oraz sklep serwisowy.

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
* `LPM` (na podświetlonym module przy zoomie `>= 1.2x`) — otwarcie karty systemu (w tym `RADAR`)
* `K` — karta kokpitu (sterowanie lotem myszką)
* `M` — multimetr i warsztat awaryjny
* `U` — terminal automatyzacji (reguły `IF / THEN`)
* `B` (po zadokowaniu) — Terminal Stacji (zlecenia, giełda, moduły, flota, serwis)
* `E` — zamknięcie otwartych paneli systemowych
* `ESC` — menu pauzy / zapis gry / powrót do Menu Głównego
* `C` — zmiana slotu ładunku (`BRAK` / `PRZÓD` / `TYŁ LEWO` / `TYŁ PRAWO`) i przeliczenie `CoM`
* `T` — linia predykcji toru lotu
* `,` / `.` (lub `[` / `]`) — Time Warp (`1x`–`3000x`)
* `R` — szybkie tankowanie i reset systemów (pomocnicze)
* `F2` — edytor mapy (`1` Planeta, `2` Stacja, `3` Asteroida, `LPM` postaw, `PPM` usuń, zapis/odczyt `data/system_map.json`)

---

## Dokumentacja i struktura projektu

* [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — pełna mapa plików i odpowiedzialności skryptów/scen
* [docs/ROADMAP.md](docs/ROADMAP.md) — fazy rozwoju i log zmian
* [docs/GDD.md](docs/GDD.md) & [docs/TDD.md](docs/TDD.md) — dokumentacja projektowa i techniczna

---

## Uruchomienie i szybki test z CLI

```powershell
.\Godot_v4.8-stable_win64.exe --headless --quit-after 2 --path .
```
