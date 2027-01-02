# REPAIR PLAN: OUTPOST ZERO: HAULER & RIG

> **Cel dokumentu:** Lista zweryfikowanych błędów, luk logicznych i problemów technicznych wykrytych podczas audytu projektu (stan na commit `6699bf5`), przygotowana z myślą o wdrożeniu przez kolejne agenty LLM.
> **Zasada weryfikacji:** Po każdej serii poprawek należy przetestować w Godocie **obie** główne sceny:
> ```powershell
> cmd /c "Godot_v4.8-stable_win64.exe --headless --quit-after 2 --path . scenes/main_menu.tscn 2>&1"
> cmd /c "Godot_v4.8-stable_win64.exe --headless --quit-after 2 --path . scenes/main.tscn 2>&1"
> ```

---

## 1. Błędy Krytyczne (Priorytet P0)

### `[x] BUG-01`: Autoload `TestCircuit` zostawia spalony bezpiecznik `fuse_01` na starcie
* **Pliki:** `scripts/core/test_circuit.gd` (linie 60–65), `project.godot`
* **Przyczyna:** `TestCircuit` uruchamia się automatycznie jako Autoload przy starcie gry i na końcu `_ready()` wywołuje `fuse.apply_damage(100.0)`, nie naprawiając go potem. Jeśli gra startuje bezpośrednio z `scenes/main.tscn` (lub gracz wczytuje zapis bez resetu węzłów), statek ma od razu spalony główny bezpiecznik.
* **Jak naprawić:**
  1. Na końcu `TestCircuit._ready()` dodać `fuse.repair()` oraz `sim.propagate_voltage()` (albo przenieść tworzenie obwodu `battery_01 -> breaker_01 -> fuse_01 -> pump_01` do `ShipSimulation.ensure_ship_systems()` i zostawić `TestCircuit` wyłącznie jako opcjonalny test, który zawsze sprząta po sobie).

### `[x] BUG-02`: `SaveManager` nie zapisuje stanów węzłów `SystemNode` ani wrogów dla kontraktów `COMBAT`
* **Pliki:** `scripts/core/save_system.gd` (`save_game`, `load_game`)
* **Przyczyna:**
  1. Zapisywane są pola ogólne `ShipSimulation` (`credits`, `hull_hp`, `reputation`), ale **nie** stan 12 węzłów `SystemNode` (`health`, `is_enabled`, `pressure_in`, `fault_state`). Po wczytaniu gry awarie, poziom tlenu `O2`, HP silnika czy wyłączone bezpieczniki ulegają desynchronizacji.
  2. Aktywne kontrakty `[BOJOWY]` są zapisywane w `dock.active_contracts`, ale `CombatSystem.enemies` nie jest zapisywane ani odtwarzane — po wczytaniu gry cel bojowy znika z mapy i misji nie da się ukończyć.
  3. Pola `Vector2` (`target_pos`, `approx_pos`) w `active_contracts` są serializowane przez `JSON.stringify` jako stringi zamiast jawnych tablic `[x, y]`.
* **Jak naprawić:**
  1. W `save_game()` zapisać sekcję `"nodes"` z polami `health`, `is_enabled`, `pressure_in`, `fault_state` dla wszystkich węzłów `SystemNode` pod `ShipSimulation`.
  2. W `save_game()` zserializować `Vector2` w `active_contracts` jako `[v.x, v.y]` oraz zapisać listę żywych wrogów z `dock.combat_system.enemies` (lub w `load_game()` oczyścić `combat_system.projectiles`/`enemies` i odtworzyć wrogów dla każdego wczytanego kontraktu `COMBAT`).
  3. W `load_game()` przywrócić stany `"nodes"`, wywołać `sim.propagate_voltage()` i zresetować `ship.is_game_over = false`.

### `[x] BUG-03`: Tunneling przez planety i gwiazdę `SOL` podczas wysokiego Time Warp (`500x`–`3000x`)
* **Pliki:** `scripts/ship/ship_view.gd` (linie 422–454)
* **Przyczyna:** W pętli `for _i in range(steps):` dla `warp_factor > 1.0` aktualizowana jest pozycja `global_position`, ale `_check_celestial_proximity_and_collision()` jest wywoływane dopiero **po zakończeniu całej pętli**. Przy `3000x` statek może w jednej klatce przeskoczyć całą planetę bez zderzenia i bez automatycznego zrzutu czasu do `1x`.
* **Jak naprawić:**
  1. Wywoływać `_check_celestial_proximity_and_collision(dock.map_data, dock)` wewnątrz każdego podkroku pętli `for _i in range(steps):`.
  2. Jeśli funkcja zrzuciła `time_scale_idx` do `0` albo wywołała `is_game_over` / kolizję — przerwać pętlę (`break`), skalując proporcjonalnie `extra_dt` dla `step_warp` i `step_world_warp`.

### `[x] BUG-04`: Podwójna integracja ruchu `RigidBody2D` podczas Time Warp (`warp_factor + 1` zamiast `warp_factor`)
* **Pliki:** `scripts/ship/ship_view.gd` (linie 422–436)
* **Przyczyna:** Dla `warp_factor > 1.0` pętla sub-kroków całkuje pełne `sim_dt = delta * warp_factor` bezpośrednio do `global_position`, podczas gdy silnik fizyczny Godota (`RigidBody2D`) w tej samej klatce również przesuwa statek o `linear_velocity * delta`. Powoduje to błąd tempa (np. `6x` zamiast `5x`) oraz lekkie rozjeżdżanie się trajektorii orbitalnej z krzywą przewidywaną w `world_renderer.gd`.
* **Jak naprawić:**
  1. W gałęzi `elif warp_factor > 1.0:` całkować w sub-krokach dokładnie `extra_dt = delta * (warp_factor - 1.0)` (zgodnie z `step_warp(extra_dt)` i `step_world_warp(extra_dt)`), a dla bazowego `1.0 * delta` nadal wywoływać `apply_central_force(grav_accel * mass)` — albo wyłączyć integrację fizyki `RigidBody2D` (`freeze = true` w czasie warp, `freeze = false` przy `1x`) i integrować pełne `sim_dt` jednolitym integratorem.

### `[x] BUG-05`: W trybie `EDYTOR MAPY [F2]` działa fizyka statku, spalanie, awarie i sterowanie `WASD` przy wpisywaniu nazw
* **Pliki:** `scripts/ship/ship_view.gd` (`_physics_process`, `_unhandled_input`, `_process_flight_controls`), `scripts/world/map_editor.gd`
* **Przyczyna:** `ship_view.gd` nie sprawdza `dock.map_editor.editor_mode`. Podczas korzystania z Edytora Świata statek w tle nadal podlega grawitacji, może rozbić się o planetę (wywołując `GAME OVER`), a wpisywanie nazwy stacji/planety w `LineEdit` (zawierającej litery `W`, `A`, `S`, `D`, `Spacja`) uruchamia ciągi silnika i hamowanie!
* **Jak naprawić:**
  1. W `ship_view.gd` dodać pomocniczą metodę `_is_editor_active(dock) -> bool`.
  2. Gdy edytor jest aktywny: w `_physics_process` aktualizować tylko `cam.update_follow` / brak ruchu statku (`linear_velocity = Vector2.ZERO`, brak awarii, brak kolizji, brak grawitacji i brak `_process_flight_controls`); w `_unhandled_input` przepuszczać wyłącznie obsługę kamery (zoom / panning MMB).
  3. W `map_editor.gd` ignorować klawisze `1`–`4` gdy focus jest w `LineEdit` lub `SpinBox` (`get_viewport().gui_get_focus_owner() is LineEdit`).

---

## 2. Błędy Średnie (Priorytet P1 — Balans, Logika i UI)

### `[x] BUG-06`: Brak możliwości naprawy uszkodzonego silnika `engine_01`
* **Pliki:** `scripts/panels/panel_engine.gd`, `scripts/core/ship_simulation.gd`
* **Przyczyna:** Po wdrożeniu uszkodzeń termicznych silnika na zworce (`eng_n.apply_damage(6.0 * delta)`), HP `engine_01` spada (co zmniejsza ciąg poniżej 50% HP i psuje silnik przy 0%). Jednak w `panel_engine.gd` brakuje przycisku naprawy i wyświetlania HP `engine_01`, a płatny serwis na stacji (`repair_hull_full_paid()`) naprawia wyłącznie `hull_hp`, zostawiając uszkodzone moduły.
* **Jak naprawić:**
  1. Dodać regułę `engine_01` w `ShipSimulation.get_repair_requirement()` i `repair_system_stepped()` (np. Krok 1: schłódź silnik `< 50°C` i wyłącz `breaker_01`; Krok 2: napraw `-1` złom).
  2. W `panel_engine.gd` dodać etykietę sprawności/HP silnika oraz przycisk naprawy podpięty pod `repair_system_stepped("engine_01")`.
  3. W `ShipSimulation.repair_hull_full_paid()` dodać również regenerację `health = 100.0` wszystkich uszkodzonych modułów na stacji.

### `[x] BUG-07`: Eksploit `AWARYJNE CHŁODZENIE (-25°C)` + błędna jednostka paliwa w `panel_engine.gd` + debugowy przycisk w `panel_breaker_box.gd`
* **Pliki:** `scripts/panels/panel_engine.gd` (linie 42–67), `scripts/panels/panel_breaker_box.gd` (linia 54)
* **Przyczyna:**
  1. W `panel_engine.gd` przycisk `AWARYJNE CHŁODZENIE (-25°C)` nie ma żadnego cooldownu ani kosztu — można go spamować i całkowicie wyłączyć ryzyko przegrzewania.
  2. W linii 55 `panel_engine.gd` wyświetla `PALIWO: %.1f%%` z surowym `ship.fuel` (co przy `HAULER`/`BEHEMOTH` pokazuje np. `115.0%` lub `180.0%`).
  3. W `panel_breaker_box.gd` nadal znajduje się testowy przycisk `SYMULUJ SPALENIE` z wczesnej fazy prototypu.
* **Jak naprawić:**
  1. W `panel_engine.gd` dodać cooldown `15 s` na awaryjne chłodzenie oraz koszt (np. spadek ciśnienia `cooling_01.pressure_in -= 15.0` lub `-2.0` paliwa) oraz przeliczać procent paliwa jako `(ship.fuel / maxf(1.0, ship.max_fuel)) * 100.0`.
  2. Usunąć (lub ukryć poza trybem debug) przycisk `SYMULUJ SPALENIE` w `panel_breaker_box.gd`.

### `[x] BUG-08`: `panel_cargo.gd` niszczy i tworzy przyciski co `0.1 s` (gubienie kliknięć)
* **Pliki:** `scripts/panels/panel_cargo.gd` (linie 68–137)
* **Przyczyna:** `_refresh_ui()` wywoływane przez `ui_timer` co `0.1 s` zawsze wywołuje `_rebuild_items()`, które robi `ch.queue_free()` na przyciskach `DO ZBIORN. +20%` i `WYRZUĆ`. Jeśli kliknięcie wypadnie w momencie odświeżenia, sygnał `pressed` może nie zadziałać.
* **Jak naprawić:**
  1. Dodać cache sygnatury (`var _last_sig: String = ""`) analogiczny do `panel_journal.gd` — przebudowywać dzieci `items_container` tylko wtedy, gdy zmienił się skład ładowni, masa kontraktu lub stan paliwa.

### `[x] BUG-09`: Zapis mapy w Edytorze (`ZAPISZ JSON`) nie zadziała w wyeksportowanym pliku `.exe`
* **Pliki:** `scripts/world/map_data.gd` (`MAP_FILE_PATH = "res://data/system_map.json"`), `scripts/world/map_editor.gd`
* **Przyczyna:** W wyeksportowanej grze z osadzonym `.pck` katalog `res://` jest tylko do odczytu (`FileAccess.WRITE` na `res://data/system_map.json` zwraca `null`). Ponadto usunięcie stacji z inspektora (`_on_delete_selected`) nie odświeża `MarketSystem` ani indeksów w `station_dock.active_contracts`.
* **Jak naprawić:**
  1. Dodać `const USER_MAP_PATH: String = "user://system_map.json"`. W `save_to_json()` zapisywać do `USER_MAP_PATH` (a w edytorze Godota opcjonalnie też do `MAP_FILE_PATH` jeśli `OS.has_feature("editor")`). W `load_from_json()` sprawdzać najpierw `USER_MAP_PATH`, a gdy brak — domyślny `MAP_FILE_PATH`.
  2. Przy usunięciu stacji w `map_editor.gd` wyemitować sygnał/odświeżyć `market_system.initialize(map_data.stations.size(), map_data.stations)` i usunąć/poprawić nieaktualne `target_idx` w `active_contracts`.

### `[x] BUG-10`: Niepełne pokrycie Fazy 14 (`mining_01`) oraz brak nowych modułów w Multimetrze (`panel_workshop.gd`)
* **Pliki:** `scripts/panels/panel_mining.gd` (linia 116), `scripts/panels/panel_workshop.gd` (linie 16–25), `scripts/core/ship_simulation.gd`
* **Przyczyna:**
  1. `panel_mining.gd` nadal korzysta z prostego `sim.repair_system("mining_01")` zamiast wieloetapowego `repair_system_stepped("mining_01")` z Fazy 14.
  2. Multimetr w `panel_workshop.gd` ma sondy tylko dla 8 węzłów (brakuje `engine_01`, `radar_01`, `mining_01`, `weapon_01`).
* **Jak naprawić:**
  1. Dodać `mining_01` do `get_repair_requirement()` i `repair_system_stepped()` (Krok 1: wyłącz laser `[OFF]`; Krok 2: napraw `-1` złom) i podpiąć w `panel_mining.gd`.
  2. Dodać trzeci rząd sond w `panel_workshop.gd` (`ENGINE`, `RADAR`, `MINING`, `WEAPON`).

---

## 3. Usprawnienia i Porządki (Priorytet P2)

### `[x] BUG-11`: Zbędny podprojekt `nowy-projekt-gry/` w repozytorium
* **Pliki:** `nowy-projekt-gry/`
* **Przyczyna:** W repozytorium nadal leży stary, pusty podprojekt Godota, powodujący ostrzeżenie przy każdym imporcie i eksporcie: `WARNING: Detected another project.godot at res://nowy-projekt-gry`.
* **Jak naprawić:** Usunąć folder z repozytorium (`git rm -r nowy-projekt-gry`).

### `[x] BUG-12`: Sztywne pozycje okien modalnych i wymuszanie rozdzielczości `1920×1080`
* **Pliki:** `scripts/ui/main_menu.gd` (linie 17–18, 36, 94), `scripts/ship/ship_view.gd` (linie 109–110), `scripts/ship/ship_hud.gd` (`pause_panel`, `game_over_panel`, `help_panel`, `toast_panel`), `scripts/world/map_editor.gd` (`inspector_panel`)
* **Przyczyna:** `DisplayServer.window_set_size(Vector2i(1920, 1080))` na monitorach o niższej rozdzielczości (np. laptopy `1366×768` lub `1920×1080` ze skalowaniem DPI 125%) wypycha okno poza ekran, a sztywne `position = Vector2(...)` bez anchorów rozjeżdżają się na proporcjach innych niż `16:9`.
* **Jak naprawić:**
  1. Usunąć ręczne `DisplayServer.window_set_size` ze skryptów (zostawić konfigurację w `project.godot` + ewentualnie `window_set_mode(WINDOW_MODE_MAXIMIZED)`).
  2. Zamienić stałe `position` w oknach modalnych (`Menu`, `Pauza`, `Pomoc`, `Game Over`, `Toast`) na kotwice `anchor_left/right = 0.5`, `anchor_top/bottom = 0.5`, a dla `inspector_panel` w `map_editor.gd` na kotwicę do prawej krawędzi (`anchor_left = 1.0, anchor_right = 1.0`).

### `[x] BUG-13`: Brak wizualnego feedbacku (pasek HP i alert) po postrzeleniu statku NPC
* **Pliki:** `scripts/world/world_renderer.gd`, `scripts/world/combat_system.gd`
* **Przyczyna:** Gracz widzi komunikat dopiero w momencie zniszczenia cywilnego statku NPC (`-20 REP`), natomiast pojedyncze przypadkowe trafienie nie daje ostrzeżenia ani paska HP nad NPC.
* **Jak naprawić:**
  1. W `combat_system.gd` przy trafieniu NPC (gdy jeszcze żyje) wyświetlić Toast `"UWAGA! OSTRZELANO STATEK CYWILNY %s!"` i dodać wpis do logu.
  2. W `world_renderer.gd` rysować mały pasek HP nad NPC, jeśli `npc.get("hp", 90.0) < npc.get("max_hp", 90.0)`.

### `[x] BUG-14`: Czyszczenie stanu `CombatSystem` i kompatybilność wsteczna zapisów przy `Nowa Gra` / `Wczytaj Grę`
* **Pliki:** `scripts/core/save_system.gd`
* **Przyczyna:** Jeśli gracz wczyta stary zapis (sprzed Fazy 13.5, bez klucza `active_contracts`), stare pole `active_target_index` nie jest konwertowane do nowej tablicy `active_contracts` i zostaje wyzerowane przy pierwszym wywołaniu `_sync_tracked_fields()`.
* **Jak naprawić:** W `load_game()` dodać prostą migrację: jeśli `dock_d` nie ma `"active_contracts"`, ale `active_target_index >= 0`, utworzyć 1 wpis w `dock.active_contracts` z zapisanego celu i wypłaty.

---

## Sugerowana kolejność realizacji przez kolejny model LLM
1. **Paczka 1 (Krytyczna stabilność):** `BUG-01`, `BUG-02`, `BUG-03`, `BUG-04`, `BUG-05`
2. **Paczka 2 (Balans i UX paneli):** `BUG-06`, `BUG-07`, `BUG-08`, `BUG-09`, `BUG-10`
3. **Paczka 3 (Szlify i skalowanie):** `BUG-11`, `BUG-12`, `BUG-13`, `BUG-14`
