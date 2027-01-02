# ARCHITECTURE: OUTPOST ZERO: HAULER & RIG

> Dokument opisuje strukturę plików projektu oraz odpowiedzialność każdego skryptu i sceny.  
> **Zasada utrzymania:** Przy każdym dodaniu, usunięciu lub podziale pliku należy zaktualizować ten dokument.

---

## 1. Konfiguracja i Autoloads
* `project.godot` — główna konfiguracja projektu (Godot 4.8), scena startowa `res://scenes/main_menu.tscn`, definicje Autoloadów:
  * `ShipSimulation` -> `res://scripts/core/ship_simulation.gd`
  * `TestCircuit` -> `res://scripts/core/test_circuit.gd`
  * `SaveManager` -> `res://scripts/core/save_system.gd`
  * `AudioManager` -> `res://scripts/core/audio_manager.gd`
* `.gitignore` — ignoruje `.godot/`, `/android/` oraz `*.exe` (w tym lokalną binarkę `Godot_v4.8-stable_win64.exe`).
* `README.md` — opis projektu, sterowanie i komenda testu headless.

---

## 2. Dokumentacja (`/docs`)
* `docs/GDD.md` — Game Design Document (filary gry, pętle rozgrywki, systemy, anti-scope).
* `docs/TDD.md` — Technical Design Document (stos technologiczny, separacja symulacji i UI).
* `docs/ROADMAP.md` — aktualny stan faz (`DONE` / `ACTIVE`), lista zadań i `Log zmian`.
* `docs/IDEAS.md` — skrzynka na luźne pomysły między sesjami (`Nowe` / `Zaakceptowane` / `Odrzucone`).
* `docs/ARCHITECTURE.md` — ten plik (mapa plików i odpowiedzialności).
* `docs/ASSETS_SPEC.md` — specyfikacja wszystkich wymaganych grafik 2D i plików audio (aktualizowana na bieżąco przy nowych modułach/obiektach).
* `web/index.html` — statyczna strona prezentacyjna gry w stylu karty Steam (galeria z `web/screenshots/`, opis filarów i funkcjonalności).

---

## 3. Dane (`/data`)
* `data/system_map.json` — definicja układu planetarnego (`bodies`, `stations`, `asteroids`) wczytywana i zapisywana przez `MapData`.

---

## 4. Sceny (`/scenes`)
* `scenes/main_menu.tscn` — scena startowa z Menu Głównym (Nowa Gra, Wczytaj Grę, Edytor Świata, Wyjście).
* `scenes/main.tscn` — główna scena gry; zawiera instancję `ShipView` (`scenes/ship/ship_view.tscn`) oraz węzeł świata `Node2D` ze skryptem `station_dock.gd`.
* `scenes/ship/ship_view.tscn` — scena statku (`RigidBody2D` ze skryptem `ship_view.gd`).
* `scenes/panels/panel_breaker_box.tscn` — scena karty rozdzielni elektrycznej (`Control` ze skryptem `panel_breaker_box.gd`).
* `scenes/panels/panel_cooling.tscn` — scena karty układu chłodzenia (`panel_cooling.gd`).
* `scenes/panels/panel_reactor.tscn` — scena karty reaktora głównego (`panel_reactor.gd`).
* `scenes/panels/panel_rcs.tscn` — scena karty systemu manewrowego RCS (`panel_rcs.gd`).
* `scenes/panels/panel_life_support.tscn` — scena karty podtrzymywania życia O2 (`panel_life_support.gd`).
* `scenes/panels/panel_engine.tscn` — scena karty silnika głównego (`panel_engine.gd`).
* `scenes/panels/panel_cockpit.tscn` — scena karty kokpitu do sterowania lotem myszką (`panel_cockpit.gd`).
* `scenes/panels/panel_workshop.tscn` — scena multimetru i warsztatu awaryjnego (`panel_workshop.gd`).
* `scenes/panels/panel_station.tscn` — scena terminala stacji (`panel_station.gd`).
* `scenes/panels/panel_radar.tscn` — scena karty radaru taktycznego (`panel_radar.gd`).
* `scenes/panels/panel_automation.tscn` — scena terminala automatyzacji i reguł alarmowych (`panel_automation.gd`).
* `scenes/panels/panel_mining.tscn` — scena modułu górniczego i naprawy kadłuba (`panel_mining.gd`).
* `scenes/panels/panel_cargo.tscn` — scena panelu ładowni statku (`panel_cargo.gd`).
* `scenes/panels/panel_journal.tscn` — scena Dziennika Misji (`panel_journal.gd`).

---

## 5. Skrypty (`/scripts`)

### `/scripts/core` (Rdzeń symulacji — bez zależności od UI)
* `scripts/core/system_node.gd` — bazowa klasa węzła systemu (`id`, `node_type`, `inputs`, `outputs`, `health`, `is_enabled`, `voltage_in`, `pressure_in`, `fault_state`, `apply_damage()`).
* `scripts/core/ship_simulation.gd` *(Autoload `ShipSimulation`)* — pętla tick (`0.2 s`), propagacja napięcia w obwodzie, metody `toggle_breaker()`, `blow_fuse()`, `replace_fuse()`, `add_credits()`, `buy_spare_fuse()` oraz stan `credits`, `spare_fuses`, `fuse_price`.
* `scripts/core/test_circuit.gd` *(Autoload `TestCircuit`)* — tworzy testowy obwód `battery_01 -> breaker_01 -> fuse_01 -> pump_01` i wykonuje weryfikację startową w konsoli.
* `scripts/core/save_system.gd` *(Autoload `SaveManager`)* — zapis/odczyt gry (`user://savegame.json`), flagi startowe menu i reset stanu nowej gry.

### `/scripts/ui` (Interfejs globalny)
* `scripts/ui/main_menu.gd` — logika Menu Głównego (`scenes/main_menu.tscn`).
* `scripts/ui/ui_theme.gd` — wspólne style *Cassette Futurism* (`StyleBoxFlat` dla paneli, przycisków i pasków postępu).

### `/scripts/panels` (Karty systemów — Tactile UI)
* `scripts/panels/panel_base.gd` — wspólna klasa bazowa kart (ramka, dźwięk kliknięcia `AudioStreamWAV`, timer odświeżania `0.1 s`, przycisk `ZAMKNIJ [E]`).
* `scripts/panels/panel_breaker_box.gd` — UI rozdzielni (`BUS A`, `BUS B`, bezpiecznik, zworka bypass, krosownica pinów i bateria awaryjna).
* `scripts/panels/panel_cooling.gd` — UI chłodzenia (pompa, zawór przepływu, ciśnienie, minigra `hold & release` spawarki).
* `scripts/panels/panel_reactor.gd` — UI reaktora (SCRAM/ON, pręty kontrolne, minigra stabilizacji termicznej).
* `scripts/panels/panel_rcs.gd` — UI systemu RCS (zawór odcinający, LED zasilania, odblokowanie zaworu).
* `scripts/panels/panel_life_support.gd` — UI podtrzymywania życia (płuczka O2, poziom tlenu, minigra `hold & release` wymiany filtra).
* `scripts/panels/panel_engine.gd` — UI silnika głównego (temperatura, zasilanie pompy, awaryjne chłodzenie).
* `scripts/panels/panel_cockpit.gd` — UI kokpitu (przepustnica ciągu, przyciski obrotu/hamowania RCS, kurs i prędkość).
* `scripts/panels/panel_workshop.gd` — UI multimetru (8 sond pomiarowych, tryb `VDC` / `Ω`) i warsztatu awaryjnego (crafting ze złomu).
* `scripts/panels/panel_station.gd` — UI terminala stacji (`[B]`): tablica zleceń (wybór kontraktu i slotu załadunku), ulepszenia 5 modułów, zakup nowych klas statków i serwis.
* `scripts/panels/panel_radar.gd` — UI radaru taktycznego (zasilanie, suwak wzmocnienia, oscyloskop CRT do kalibracji i lista kontaktów NPC).
* `scripts/panels/panel_automation.gd` — UI terminala automatyzacji (`[U]`): budowanie i zarządzanie regułami `IF [czujnik] [>/<] [próg] THEN [akcja]`.
* `scripts/panels/panel_mining.gd` — UI lasera górniczego (`[G]`) i łatania kadłuba ze złomu.
* `scripts/panels/panel_cargo.gd` — UI ładowni (`[L]`): podgląd wydobytej rudy, towarów, kontraktu, wyrzucanie ładunku i rozkład `CoM`.
* `scripts/panels/panel_journal.gd` — UI Dziennika Misji (`[J]`): podgląd do 4 aktywnych kontraktów, postęp skanowania/ładunku, śledzenie celu i porzucanie zleceń.

### `/scripts/ship` (Statek 2D)
* `scripts/ship/ship_view.gd` — rdzeń fizyki `RigidBody2D`, obsługa ciągu/RCS/hamowania, paliwo, temperatura, ładunek (`CoM`), stany podsystemów, losowe awarie, Time Warp oraz koordynacja modułów potomnych.
* `scripts/ship/ship_camera.gd` *(klasa `Camera2D`)* — zoom kółkiem myszy, panning (MMB), blokada kamery (`[F]`), próg trybu wnętrza (`INTERIOR_ZOOM_THRESHOLD = 1.2`).
* `scripts/ship/ship_hud.gd` *(klasa `CanvasLayer`)* — górny HUD lotu, dolny pasek telemetrii (6 wskaźników), obsługa otwierania/zamykania `breaker_panel` i `detail_panel`.
* `scripts/ship/ship_renderer.gd` *(klasa `Node2D`)* — rysowanie 2D statku (`_draw`): linia trajektorii, kadłub, sloty ładunku, LED, hotspoty systemów, płomień silnika, dysze RCS, znacznik `CoM`.

### `/scripts/world` (Świat, stacje, edytor)
* `scripts/world/station_dock.gd` — wykrywanie dokowania, pętla kontraktów A→B, serwis statku (tankowanie/chłodzenie), twarde uderzenia, HUD statusu i przycisk zakupu bezpiecznika.
* `scripts/world/map_data.gd` *(klasa `RefCounted`)* — model danych (`bodies`, `stations`, `asteroids`), zapis/odczyt `data/system_map.json`, dodawanie/usuwanie obiektów.
* `scripts/world/map_editor.gd` *(klasa `Node2D` + `CanvasLayer`)* — tryb edytora mapy (`F2`), panel narzędzi (`1` Planeta, `2` Stacja, `3` Asteroida, `4` Edycja parametrów w inspektorze, `ZAPISZ`/`WCZYTAJ JSON`) oraz obsługa kliknięć na mapie.
* `scripts/world/world_renderer.gd` *(klasa `Node2D`)* — rysowanie orbit, Słońca (`SOL`), planet, asteroid, stacji, zasięgu radaru, statków NPC i skalowanych etykiet.
* `scripts/world/npc_traffic.gd` *(klasa `Node`)* — symulacja ruchu 8 statków NPC między stacjami oraz filtrowanie widoczności na podstawie zasięgu radaru.
* `scripts/world/market_system.gd` *(klasa `Node`)* — giełda surowców między stacjami (`H2`, `MET`, `ELC`, `PRT`) ze specjalizacjami stacji i wpływem reputacji, historia cen do wykresów oraz kupno/sprzedaż z kontrolą ładowności.
* `scripts/world/combat_system.gd` *(klasa `Node`)* — samoobrona kinetyczna: pociski z fizyką newtonowską, wykrywanie trafień i wrogie drony/piraci dla kontraktów bojowych.
