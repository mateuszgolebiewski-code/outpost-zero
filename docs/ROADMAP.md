# ROADMAP: OUTPOST ZERO: HAULER & RIG

> **Instrukcja dla Agenta AI:**  
> 1. Zawsze czytaj `docs/GDD.md`, `docs/TDD.md` i ten plik przed pisaniem kodu.  
> 2. Pracuj wyłącznie nad **bieżącą fazą** (Active Phase). Nie generuj systemów z przyszłych faz.  
> 3. Nie łącz logiki symulacji (`ShipSimulation`) z węzłami UI (`Control`).  
> 4. Po ukończeniu zadania zaznacz `[x]` i krótko dopisz zmienione pliki w sekcji Log.

---

## Faza 0: Fundamenty projektu (DONE)
- [x] Inicjalizacja projektu Godot 4.x (`project.godot`).
- [x] Utworzenie struktury folderów (`/docs`, `/scripts/*`, `/scenes/*`, `/data`, `/assets/*`).
- [x] Konfiguracja `.gitignore` pod Godota.

## Faza 1: Rdzeń symulacji (Core Graph – bez grafiki) (DONE)
- [x] Klasa `SystemNode` (`id`, `node_type`, `inputs`, `outputs`, `is_enabled`, `health`, `voltage_in`, `pressure_in`, `fault_state`).
- [x] Autoload `ShipSimulation` z `Timerem` (tick co `0.2 s`) i funkcją propagacji przepływu.
- [x] Testowy obwód: `battery_01 -> breaker_01 -> fuse_01 -> pump_01`.
- [x] Weryfikacja w konsoli (`print`): wyłączenie `breaker_01` lub uszkodzenie `fuse_01` odcina `pump_01`.

## Faza 2: Pierwsza interaktywna karta (Rozdzielnia – Tactile UI) (DONE)
- [x] Scena `res://scenes/panels/panel_breaker_box.tscn` (placeholderowe grafiki `ColorRect` / `Button`).
- [x] Hebelek `breaker_01` (przełączanie ON/OFF -> wywołanie `ShipSimulation`).
- [x] Gniazdo bezpiecznika `fuse_01` (wizualny stan OK/SPALONY + przycisk wymiany na nowy).
- [x] Kontrolka LED i prosta etykieta napięcia podpięte pod `voltage_in`.
- [x] Dźwięk kliknięcia przy przełączaniu (proceduralny `AudioStreamWAV`).

## Faza 3: Przekrój statku 2D i lot (DONE)
- [x] Scena `res://scenes/ship/ship_view.tscn` z klikalną ikoną rozdzielni otwierającą `panel_breaker_box` (oraz 5 dodatkowymi hotspotami systemów przy zoomie `>= 1.2x`).
- [x] Prosty `RigidBody2D` z lotem 2D (wektory ciągu, bezwładność, Time Warp, predykcja toru lotu) i układem stacji do zadokowania (`data/system_map.json`, edytor `F2`).
- [x] Przeliczanie środka ciężkości (`center_of_mass`) przy dodaniu/usunięciu testowego kontenera (`[C]`).

## Faza 4: Pierwsza pełna pętla (Vertical Slice) (DONE)
- [x] Losowa awaria bezpiecznika (`fuse_01`) podczas przelotu (przepięcie / przegrzanie / twarde lądowanie).
- [x] Ekwipunek zapasowych bezpieczników w `ShipSimulation` (wymiana zużywa zapasowy bezpiecznik).
- [x] Dokowanie, rozładunek kontenera, wypłata kredytów i zakup zapasowego bezpiecznika na stacji.

## Faza 4.5: Refaktoryzacja i modularyzacja kodu (DONE)
- [x] Rozbicie `scripts/ship/ship_view.gd` na niezależne moduły:
  - `scripts/ship/ship_camera.gd` (zoom, panning MMB, blokada kamery)
  - `scripts/ship/ship_hud.gd` (HUD, dolny pasek telemetrii, obsługa otwierania paneli)
  - `scripts/ship/ship_renderer.gd` (rysowanie 2D statku, hotspotów, płomieni, trajektorii, CoM)
- [x] Rozbicie `scripts/world/station_dock.gd` na niezależne moduły:
  - `scripts/world/map_data.gd` (model danych mapy + zapis/odczyt `system_map.json`)
  - `scripts/world/map_editor.gd` (tryb edytora `F2` i jego UI)
  - `scripts/world/world_renderer.gd` (rysowanie orbit, gwiazdy, planet, asteroid i stacji)
- [x] Weryfikacja działania w Godocie (`--headless --quit-after 2`) bez błędów.

## Faza 5: Pełna symulacja wszystkich 6 systemów i dedykowane karty (ACTIVE)
- [ ] Przeniesienie logiki `cooling`, `reactor`, `rcs`, `life_support` i `engine` do węzłów `SystemNode` w `ShipSimulation` z wzajemnymi zależnościami.
- [ ] Zastąpienie ogólnego `detail_panel` osobnymi kartami Tactile UI (zawory/pokrętła chłodzenia, sterowanie reaktorem, zawór RCS, filtr O2).

## Faza 6: Diagnostyka i rzemiosło (Multimetr i zworki)
- [ ] Multimetr z sondami do odczytu napięcia/ciągłości na stykach.
- [ ] Zworki/kable do tymczasowego mostkowania uszkodzonych linii (z ryzykiem przegrzania).

## Faza 7: Fizyka ładunku i tablica kontraktów na stacji
- [ ] Realny wpływ przesuniętego `center_of_mass` na moment obrotowy podczas pracy silnika głównego.
- [ ] Tablica wyboru zleceń na stacji (różne trasy, masy kontenerów, stawki) + rozbudowany serwis/sklep.

## Faza 8: Ekonomia surowców i automatyzacja pokładowa
- [ ] Giełda surowców między stacjami (popyt/podaż, wykresy cen).
- [ ] Terminal pokładowy z regułami alarmowymi (`IF [czujnik] [>/<] [wartość] THEN [akcja]`).

## Faza 9: Oprawa Cassette Futurism i Audio
- [ ] Docelowe sprite'y paneli i statku w `assets/sprites/`.
- [ ] Dźwięki ciągu, pomp, wentylatorów, zaworów i alarmów w `assets/audio/`.

---

## Log zmian (uzupełnia agent)
- `[INIT]` Utworzono GDD.md, TDD.md, ROADMAP.md.
- `[FAZA 0–1]` Zainicjalizowano projekt Godot 4, strukturę folderów, `.gitignore`, `SystemNode`, `ShipSimulation`, `TestCircuit` (`scripts/core/*`).
- `[FAZA 2–3]` Zaimplementowano `panel_breaker_box.gd`, `ship_view.gd`, `station_dock.gd`, `data/system_map.json` oraz `scenes/main.tscn`.
- `[PORZĄDKI]` Uporządkowano `docs/ROADMAP.md`, odhaczono Fazy 0–3 i ustawiono Fazę 4 jako aktywną.
- `[FAZA 2–3 POLISH]` Dodano sceny `scenes/panels/panel_breaker_box.tscn` i `scenes/ship/ship_view.tscn`, dopasowano układ panelu rozdzielni (360×340 + przycisk zamknięcia), dodano proceduralny dźwięk kliknięcia (`AudioStreamWAV`) oraz wyciszono powtarzalne logi w `ship_simulation.gd`.
- `[FAZA 4]` Dodano `credits`, `spare_fuses` i `fuse_price` do `ShipSimulation`, losowe przepalenie `fuse_01` w `ship_view.gd`, zużywanie zapasowych bezpieczników w `panel_breaker_box.gd` oraz przycisk zakupu bezpiecznika na stacji w `station_dock.gd`.
- `[ROADMAPA]` Dodano Fazę 4.5 (refaktoryzacja/modularyzacja) oraz Fazy 5–9.
- `[FAZA 4.5]` Rozbito `ship_view.gd` (`ship_camera.gd`, `ship_hud.gd`, `ship_renderer.gd`) oraz `station_dock.gd` (`map_data.gd`, `map_editor.gd`, `world_renderer.gd`); zweryfikowano w Godocie headless.
