# ROADMAP: OUTPOST ZERO: HAULER & RIG

> **Instrukcja dla Agenta AI:**  
> 1. Zawsze czytaj `docs/GDD.md`, `docs/TDD.md`, `docs/ARCHITECTURE.md` i ten plik przed pisaniem kodu.  
> 2. Pracuj wyłącznie nad **bieżącą fazą** (Active Phase). Nie generuj systemów z przyszłych faz.  
> 3. Nie łącz logiki symulacji (`ShipSimulation`) z węzłami UI (`Control`).  
> 4. Po ukończeniu zadania zaznacz `[x]`, krótko dopisz zmienione pliki w sekcji Log, zaktualizuj `docs/ARCHITECTURE.md` (jeśli zmieniła się struktura plików) oraz `docs/ASSETS_SPEC.md` (jeśli doszły nowe obiekty wymagające grafiki/audio).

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

## Faza 4.5: Refaktoryzacja, modularyzacja i mapa architektury (DONE)
- [x] Rozbicie `scripts/ship/ship_view.gd` na niezależne moduły (`ship_camera.gd`, `ship_hud.gd`, `ship_renderer.gd`).
- [x] Rozbicie `scripts/world/station_dock.gd` na niezależne moduły (`map_data.gd`, `map_editor.gd`, `world_renderer.gd`).
- [x] Weryfikacja działania w Godocie (`--headless --quit-after 2`) bez błędów.
- [x] Utworzenie `docs/ARCHITECTURE.md` z pełnym opisem struktury plików projektu.

## Faza 5: Pełna symulacja 6 systemów, dedykowane karty i sterowanie kokpitem (DONE)
- [x] Przeniesienie logiki `cooling`, `reactor`, `rcs`, `life_support` i `engine` do węzłów `SystemNode` w `ShipSimulation` z wzajemnymi zależnościami.
- [x] Zastąpienie ogólnego `detail_panel` osobnymi kartami Tactile UI (zawory/pokrętła chłodzenia, sterowanie reaktorem, zawór RCS, filtr O2).
- [x] Karta kokpitu sterowana myszką (przepustnica ciągu, przyciski obrotu/hamowania RCS, wskaźniki kursu) działająca równolegle z klawiaturą `WASD`.

## Faza 6: Diagnostyka i rzemiosło awaryjne (DONE)
- [x] Multimetr z sondami do odczytu napięcia/ciągłości na stykach.
- [x] Zworki/kable do tymczasowego mostkowania uszkodzonych linii (z ryzykiem przegrzania).
- [x] Prosty warsztat pokładowy: crafting podstawowych/prowizorycznych komponentów naprawczych ze złomu/części (np. prowizoryczny bezpiecznik, łata uszczelniająca).

## Faza 7: Fizyka ładunku, moduły statku i progresja (DONE)
- [x] Realny wpływ przesuniętego `center_of_mass` na moment obrotowy podczas pracy silnika głównego.
- [x] Tablica wyboru zleceń na stacji (bliskie i dalekie trasy, różne masy i stawki) + rozbudowany serwis/sklep.
- [x] Modułowość statku: możliwość dokupowania i modyfikowania modułów (zbiorniki paliwa / zasięg, reaktor, chłodnica, ładownia).
- [x] Progresja floty: start małą jednostką o ograniczonym zasięgu i możliwość zakupu większego statku po zarobieniu kredytów.

## Faza 8: Radar, ruch NPC, ekonomia i automatyzacja (DONE)
- [x] Radar jako moduł `SystemNode` (zależny od zasilania, ulepszeń i awarii) — wykrywanie obiektów/statków w zasięgu.
- [x] Proste statki NPC przemieszczające się między stacjami, widoczne zgodnie z zasięgiem i stanem radaru.
- [x] Giełda surowców między stacjami (popyt/podaż, wykresy cen).
- [x] Terminal pokładowy z regułami alarmowymi (`IF [czujnik] [>/<] [wartość] THEN [akcja]`).

## Faza 9: System gry (Menu Główne, Zapis/Wczytanie, Edytor) (DONE)
- [x] Scena `main_menu.tscn` (Nowa Gra, Wczytaj Grę, Edytor Świata, Wyjście).
- [x] System zapisu i wczytania stanu gry (`user://savegame.json`: statek, moduły, kredyty, ekwipunek, aktywny kontrakt).
- [x] Bezpośrednie przejście do edytora świata z poziomu Menu Głównego i powrót do menu.

## Faza 10: Szlify HUD, Opcje i Specyfikacja Assetów (DONE)
- [x] Dokument `docs/ASSETS_SPEC.md` (konkretne cechy modeli 2D w rzucie prostokątnym, rozdzielczości w px, formaty, nazwy plików i foldery docelowe w `assets/sprites/`).
- [x] Odświeżenie HUD i okien w kierunku docelowej estetyki *Cassette Futurism* (spójna paleta, pasy ostrzegawcze, czytelniejsze paski i kontrolki).
- [x] Okno **OPCJE** w Menu Głównym (m.in. suwak ilości statków NPC oraz konfiguracja zapisu).

## Faza 11: Skala Układu, Grawitacja i Time Warp 3000x (DONE)
- [x] Zwiększenie skali układu planetarnego oraz przebudowa Time Warp do `3000x` (bezpieczny krok symulacji bez psucia fizyki i timerów UI).
- [x] Parametry fizyczne obiektów (masa gwiazdy, planet, baz i statków) oraz przyciąganie grawitacyjne (SOI) z wektorem grawitacji na HUD.

## Faza 12: HP Kadłuba, Degradacja Modułów i Górnictwo (DONE)
- [x] System HP kadłuba oraz stopniowa degradacja modułów przy uszkodzeniach i kolizjach (wpływ na sprawność i zależności w `ShipSimulation`).
- [x] Proceduralne pola asteroid i szczątków na mapie.
- [x] Moduł wydobywczy (wiertło/laser górniczy: pobór mocy, grzanie, awarie) umożliwiający samodzielne wydobycie złomu i rudy.

## Faza 12.5: Poprawki z testów, optymalizacja i widok radarowy (DONE)
- [x] Pauza symulacji i fizyki przy otwartym menu `[ESC]` (`get_tree().paused`).
- [x] Optymalizacja rysowania trajektorii lotu (pojedyncza cienka linia zamiast pętli kresek).
- [x] Unieruchomienie zadokowanego statku (brak oddziaływania grawitacji podczas dokowania).
- [x] Blokada lasera górniczego przy pełnej ładowni + komunikat w panelu `[G]`.
- [x] Precyzyjny suwak częstotliwości awarii (`0.00` – `1.00`) w Opcjach Menu Głównego.
- [x] Odświeżanie listy zleceń na stacji (przycisk + timer co kilka minut).
- [x] Widok radarowy przy oddalonej kamerze (`zoom < 0.08`: statek gracza i NPC jako trójkąty; detale przy przybliżeniu).

## Faza 12.6: Poprawki sterowania, dokowania i panel Ładowni (DONE)
- [x] Blokada klikania przycisków przez `Spację` (`focus_mode = FOCUS_NONE` na przyciskach HUD i paneli).
- [x] Ręczne dokowanie i oddokowanie przyciskiem `ZADOKUJ` / `ODDOKUJ` w HUD stacji (koniec automatycznego przyklejania).
- [x] Pełne przetasowanie ofert przy odświeżaniu zleceń na stacji.
- [x] Jednostki odległości w `km` (stacje, kontrakty, radar, NPC).
- [x] Usunięcie testowego przycisku `[C] ŁADUNEK` oraz rysowania kontenerów na sprite'ach kadłuba.
- [x] Nowy panel `ŁADOWNIA` (`panel_cargo.tscn/.gd`, `[L]`) pokazujący wydobytą rudę, towary, złom i pozwalający rozkładać ładunek między sekcjami (`CoM`) lub go wyrzucać.

## Faza 12.7: Skala realistyczna, alerty awarii, Pomoc [?] i ekonomia paliwa (DONE)
- [x] Realistyczna skala wyświetlana (np. `1 jednostka świata = 100 km` -> `64 000` = `6.4 mln km`) bez naruszania precyzji `float32` fizyki i kamery.
- [x] Znikający po kilku sekundach baner ostrzegawczy (Toast) na górze ekranu przy wystąpieniu dowolnej awarii i zrzucie Time Warp.
- [x] Okno `POMOC` (`[?]` w HUD / `[F1]`): zwięzły opis pętli gry, sterowania i obsługi systemów.
- [x] Wolniejsze zużycie paliwa (`fuel_burn_rate`, `rcs_fuel_rate`), usunięcie testowego przycisku `[R] TANKUJ`, przelewanie zapasowego towaru `H2` z ładowni do zbiornika oraz wezwanie holownika/tankowca `[SOS]` przy `0%` paliwa (za kredyty lub na dług).

## Faza 12.8: Poprawki z testów (zworka, alarmy modułów, wsparcie HD planet) (DONE)
- [x] Realne uszkodzenia termiczne silnika i kadłuba przy przegrzaniu na zworce + stopienie zworki po 3.5 s.
- [x] Pulsowanie uszkodzonych modułów na czerwono w widoku wnętrza i wskaźnik alarmowy na kadłubie (`ship_renderer.gd`).
- [x] Wsparcie unikalnych tekstur HD dla 8 planet (`world_renderer.gd`) oraz aktualizacja specyfikacji rozdzielczości w `docs/ASSETS_SPEC.md`.

## Faza 13: Nowe Pętle Rozgrywki, Specjalizacje Stacji, Reputacja i Samoobrona (DONE)
- [x] Specjalizacje stacji w `MarketSystem` (`HUB`, `GÓRNICZA`, `PRZEMYSŁOWA`, `BADAWCZA`) wpływające na ceny surowców.
- [x] System reputacji gracza (`-100..100`) wpływający na ceny handlu i wypłaty misji.
- [x] Nowe typy kontraktów poza przewozem (`FRAGILE` delikatny ładunek, `SALVAGE` ratownictwo wraku, `COMBAT` zlecenia bojowe).
- [x] System samoobrony: działko kinetyczne (`[X]` uzbrojenie, śledzenie kursora, przewidywana trajektoria, strzał `LPM` z dziedziczeniem prędkości i odrzutem, limit amunicji + zakup na stacji lub crafting ze złomu w `[M]`).
- [x] Warunki przegranej (`GAME OVER`: zniszczenie kadłuba lub brak `O2`) i ekran podsumowania.

## Faza 13.5: Kalendarz/Zegar, Dziennik Zdarzeń (Log) i Dziennik Misji [J] (DONE)
- [x] Kalendarz i zegar pokładowy w skali gry (`2184-04-12 | HH:MM:SS`) zsynchronizowany z Time Warp (`ShipSimulation`, `SaveManager`, panel czasu w `ship_hud.gd`).
- [x] Panel logów wydarzeń w lewym dolnym rogu (styl MMO/CRT, kolory kategorii, zwijanie `[-]`, timestampy z zegara gry).
- [x] Możliwość przyjmowania do 4 zleceń jednocześnie (`active_contracts` w `station_dock.gd`) oraz panel `DZIENNIK MISJI` (`panel_journal.tscn/.gd`, `[J]`) z opcją śledzenia i porzucania misji.

## Faza 14: Wieloetapowe procedury naprawcze (Głęboka inżynieria) (DONE)
- [x] Zastąpienie prostego przycisku naprawy wieloetapowymi procedurami na kartach systemów (`cooling_01`, `reactor_01`, `rcs_01`, `life_support_01`, `radar_01`): zamykanie zaworów/pompy, SCRAM reaktora i opuszczenie prętów, odcięcie zasilania przed kalibracją, zużywanie łat/złomu.

## Faza 15: Proceduralne Audio Expanse, Księżyce i Frakcje (PARTIAL / AUDIO DONE)
- [x] Proceduralny Autoload `AudioManager` w stylu *Hard Sci-Fi / The Expanse* (pętle silnika, RCS tylko przy pracy dysz, laser górniczy + SFX railgun, bezpiecznika, dokowania, alarmu, trafienia) i suwak głośności w Opcjach.
- [x] 11 największych księżyców Układu Słonecznego z orbitami, SOI i kolizjami (`moon_luna.png` + odświeżony `planet_mercury.png`).
- [x] Frakcje `UN`, `MCR`, `OPA` przypisane do stacji, osobna reputacja w Dzienniku `[J]`, wrogie zachowanie NPC i płatne tankowanie na stacjach.
- [ ] Docelowa muzyka ambient (pliki użytkownika w `assets/audio/`) — przeniesiono do Fazy 20.
- [ ] Pozostałe grafiki paneli Tactile UI oraz `ship_behemoth_hull.png` HD — przeniesiono do Fazy 20 (nie ruszamy ich teraz).

## Faza 16: Głębia Inżynierii — Poziomy Awarii, Dwie Szyny Zasilania i Bateria Awaryjna (DONE)
- [x] 3 poziomy trudności awarii (`Tier 1` drobna, `Tier 2` poważna, `Tier 3` krytyczna/kaskadowa z ryzykiem przeniesienia się usterki na sąsiedni system przy zignorowaniu).
- [x] Rozdział rozdzielni na dwie szyny zasilania: `BUS A` (napęd, chłodzenie, górnictwo) i `BUS B` (O2, radar, uzbrojenie, RCS) w `ShipSimulation` i `panel_breaker_box.gd` — taktyczne odcinanie mniej ważnych systemów w kryzysie.
- [x] Akumulator awaryjny (`battery_charge` `0–100%`): ładowanie z reaktora, czasowe podtrzymanie `BUS B` po `SCRAM` lub awarii rdzenia (ze spadkiem napięcia i alertem rezerwy).
- [x] Pełny zapis i odczyt nowych parametrów zasilania i tierów awarii w `SaveManager`.

## Faza 17: Taktylne Minigierki i Subpanele Naprawcze (DONE)
- [x] **Oscyloskop radaru (`panel_radar.gd`):** subpanel CRT z dwoma suwakami (częstotliwość i faza) do zgrania fali sygnału z wzorcem (`> 90%`) przy awarii anteny.
- [x] **Krosownica pinów (`panel_breaker_box.gd`):** przy poważnym zwarciu (`bus_short_pair`) ręczne mostkowanie właściwych styków (`A-B`/`B-C`/`A-C`) na podstawie odczytu multimetru `[M]`.
- [x] **Stabilizacja reaktora (`panel_reactor.gd`):** po `SCRAM` utrzymanie wskazówki temperatury w zielonym oknie przez `~2 s` podczas podnoszenia prętów.
- [x] **Uszczelnianie wycieków (`panel_cooling.gd`, `panel_life_support.gd`):** mechanika `hold & release` spawarki/łaty w zielonym przedziale ciśnienia (`55–80%`).

## Faza 18: Pętla Dopaminowa — Seria Dostaw, Rangi Pilota i Sygnały na Trasie (DONE)
- [x] **Seria dostaw (`STREAK`):** mnożnik wypłaty (`x1.0 -> x1.1 -> x1.25 -> x1.5`) za kolejne ukończone zlecenia bez porzucenia i bez uszkodzenia delikatnego ładunku.
- [x] **Bonusy za styl** z osobnym wpisem w logu i sygnałem nagrody (*Miękkie Dokowanie* `< 12` jedn./s -> `+30 CR`, *Delikatny Ładunek 100%* -> `+20%` premii).
- [x] **Rangi pilota i cel krótkoterminowy:** progi (`Kurier` -> `Starszy Inżynier` -> `Kapitan Rigów` -> `Legenda Pasa`) oraz czytelna informacja w Terminalu/HUD, ile brakuje `CR` / `REP` do kolejnego statku lub rangi.
- [x] **Losowe sygnały `SOS` / anomalie na trasie:** słabe pingi na radarze (rzadkie kontenery `ELC`/`H2`, czarne skrzynki frakcji lub zasadzka drona piratów).
- [x] **Kontrabanda między frakcjami:** zlecenia wysokiego ryzyka (`UN <-> MCR <-> OPA`) z `2×` stawką i ryzykiem utraty reputacji / ataku patrolu.

## Faza 19: Odznaczenia, Osiągnięcia i Cel Długoterminowy (ACTIVE — PARTIAL)
- [x] Zakładka/panel `ODZNACZENIA` w Dzienniku `[J]` — 10 osiągnięć (m.in. *Okrążyć Jowisza*, *Na Oparach* `0%` paliwa bez SOS, *Dawid i Goliat*, *Górnik Pasa* `100t`, *Chirurg Orbitalny*, *Szlak Przemytnika*, *Legenda Pasa*) z nagrodami `CR`, paskiem postępu, toastem i zapisem w `SaveManager`.
- [ ] Dalekosiężny cel progresji: odblokowanie prywatnego doku orbitalnego lub specjalnej klasy statku na dalekie ekspedycje poza Neptuna (do przemyślenia).

## Faza 20: Finalne Grafiki Paneli Tactile UI, Muzyka Ambient i Wydanie 1.0
- [ ] Docelowe sprite'y paneli Tactile UI (`assets/sprites/panels/`), brakujące elementy z `docs/ASSETS_SPEC.md` oraz `ship_behemoth_hull.png` HD.
- [ ] Własna muzyka ambient w `assets/audio/` + finalny balans i eksport stabilnego wydania `v1.0`.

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
- `[ARCHITEKTURA + ROADMAPA]` Utworzono `docs/ARCHITECTURE.md` i włączono pomysły z `docs/IDEAS.md` do Faz 5–9 w `docs/ROADMAP.md`.
- `[FAZA 5]` Przeniesiono podsystemy (`reactor_01`, `cooling_01`, `rcs_01`, `life_support_01`, `engine_01`) do `ShipSimulation`, utworzono wspólną bazę `panel_base.gd` oraz 6 dedykowanych scen/skryptów kart (`panel_cooling`, `panel_reactor`, `panel_rcs`, `panel_life_support`, `panel_engine`, `panel_cockpit`) ze sterowaniem myszką (`[K]`).
- `[FAZA 6]` Dodano multimetr z sondami i warsztat awaryjny (`panel_workshop.tscn/.gd`, `[M]`), zworkę mostkującą w `panel_breaker_box.gd` (z dodatkowym grzaniem), crafting prowizorycznych bezpieczników/zworek/łat ze złomu oraz zakup złomu na stacji w `station_dock.gd`. Zaktualizowano `README.md` i `ARCHITECTURE.md`.
- `[FAZA 7]` Dodano moment obrotowy od `center_of_mass` w `ship_view.gd`, klasy statków (`SKIFF-1`, `HAULER-MK2`, `BEHEMOTH-IX`) i ulepszenia 4 modułów w `ship_simulation.gd` oraz `panel_station.tscn/.gd` (`[B]` Terminal Stacji: tablica zleceń, ulepszenia, zakup statku, serwis). Zaktualizowano `README.md` i `ARCHITECTURE.md`.
- `[FAZA 8A]` Dodano moduł radaru (`radar_01`, `radar_array`, `get_radar_range()`), kartę `panel_radar.tscn/.gd` z listą kontaktów, symulację ruchu statków NPC (`scripts/world/npc_traffic.gd`) oraz rysowanie zasięgu radaru i kontaktów NPC w `world_renderer.gd`. Zaktualizowano `ARCHITECTURE.md`.
- `[FAZA 8B]` Dodano giełdę surowców (`scripts/world/market_system.gd`, zakładka `GIEŁDA` z wykresem cen w `panel_station.gd`) oraz terminal automatyzacji (`panel_automation.tscn/.gd`, `[U]`, reguły `IF/THEN` w `ship_simulation.gd`). Zaktualizowano `README.md` i `ARCHITECTURE.md`.
- `[FAZA 9]` Dodano `SaveManager` (`scripts/core/save_system.gd`), Menu Główne (`scenes/main_menu.tscn`, `scripts/ui/main_menu.gd`), menu pauzy/zapisu pod `[ESC]` w `ship_hud.gd` oraz bezpośrednie wejście do Edytora Świata z menu i powrót (`map_editor.gd`). Zaktualizowano `README.md` i `ARCHITECTURE.md`.
- `[ROADMAPA]` Rozbudowano `docs/ROADMAP.md` o Fazy 10–14 na podstawie zaakceptowanych pomysłów z `docs/IDEAS.md`.
- `[FAZA 10 - ASSETS]` Utworzono `docs/ASSETS_SPEC.md` (specyfikacja 2D sprite'ów, wymiarów, formatów, folderów docelowych i audio) oraz dodano obowiązek jej bieżącej aktualizacji do instrukcji w `ROADMAP.md` i `ARCHITECTURE.md`.
- `[FAZA 10 - HUD]` Dodano `scripts/ui/ui_theme.gd` i odświeżono HUD, dolny pasek telemetrii (z diodami LED), `station_dock.gd` oraz `panel_base.gd` w stylu *Cassette Futurism*. Zaktualizowano `ARCHITECTURE.md`.
- `[FAZA 10 - OPCJE]` Dodano okno **OPCJE** w `main_menu.gd` (suwak liczby NPC `0–20`, przełącznik losowych awarii, usuwanie zapisu), zapis/odczyt opcji w `save_system.gd` (`user://options.json`) oraz obsługę w `npc_traffic.gd` i `ship_view.gd`.
- `[FAZA 11]` Przeskalowano `data/system_map.json` (5×), dodano masy obiektów i grawitację SOI (`map_data.gd`, `world_renderer.gd`, wektor i odczyt `G` na HUD), przeskalowano zasięg kamery i radaru oraz przebudowano Time Warp do `3000x` na bezpiecznych sub-krokach symulacji w `ship_view.gd` (z zachowaniem `Engine.time_scale = 1.0`).
- `[FAZA 12]` Dodano HP kadłuba (`hull_hp`, pasek na HUD, łatanie ze złomu, pełna naprawa na stacji) oraz stopniową degradację modułów przy `health < 50%` w `ship_simulation.gd`, proceduralne pola asteroid/szczątków (`map_data.gd`, `world_renderer.gd`) oraz moduł wydobywczy `mining_01` + `panel_mining.tscn/.gd` (`[G]`). Zaktualizowano `ASSETS_SPEC.md`, `ARCHITECTURE.md` i `README.md`.
- `[GRAFIKI]` Podpięto 19 nowych sprite'ów z `assets/sprites/` (`ships/`, `world/`, `ui/menu_bg.png`) w `ship_renderer.gd`, `world_renderer.gd` oraz `main_menu.gd`; zaktualizowano `docs/ASSETS_SPEC.md`.
- `[ROADMAPA]` Dodano Fazę 12.5 (poprawki z testów), Fazę 14 (wieloetapowe naprawy) oraz rozszerzono Fazę 13 o reputację i warunki przegranej na podstawie `docs/IDEAS.md`.
- `[FAZA 12.5]` Wdrożono pauzę przy `[ESC]` (`ship_hud.gd`), optymalizację trajektorii i widok radarowy przy `zoom < 0.08` (`ship_renderer.gd`, `world_renderer.gd`), unieruchomienie zadokowanego statku (`ship_view.gd`), blokadę lasera przy pełnej ładowni (`ship_view.gd`), suwak częstotliwości awarii `0.00–1.00` (`save_system.gd`, `main_menu.gd`) oraz odświeżanie zleceń na stacji (`station_dock.gd`, `panel_station.gd`).
- `[FAZA 12.6]` Zablokowano focus Spacji na przyciskach (`ui_theme.gd`, `panel_base.gd`), dodano ręczne `ZADOKUJ`/`ODDOKUJ` w `station_dock.gd`, prawdziwe przetasowanie ofert zleceń, jednostki w `km`, usunięto testowe `[C]` i kontenery z kadłuba (`ship_renderer.gd`) oraz dodano dedykowany panel `panel_cargo.tscn/.gd` (`[L]`). Zaktualizowano `ARCHITECTURE.md` i `README.md`.
- `[ROADMAPA]` Dodano Fazę 12.7 (realistyczna skala wyświetlana, alerty awarii, okno Pomocy `[?]`, ekonomia paliwa + ratunek `H2`/`[SOS]` i usunięcie testowego tankowania `[R]`) na podstawie `docs/IDEAS.md`.
- `[FAZA 12.7]` Wdrożono realistyczną skalę wyświetlaną (`1 jedn. = 100 km` w `UiTheme.format_distance`), baner ostrzegawczy Toast (`ship_hud.gd` + `ship_view.gd`), okno pomocy `[?]`/`[F1]`, wolniejsze zużycie paliwa, usunięto `[R] TANKUJ`, dodano przelewanie `H2` w `panel_cargo.gd` oraz wezwanie holownika `[!] SOS` (`+25%` paliwa za `300 CR` / dług). Dodano `export_presets.cfg` pod eksport Windows Desktop `.exe`.
- `[FAZA 12.8 & 13]` Wdrożono uszkodzenia i stopienie zworki przy przegrzaniu (`ship_view.gd`), pulsowanie uszkodzonych modułów (`ship_renderer.gd`), wsparcie dedykowanych tekstur HD planet (`world_renderer.gd`, `ASSETS_SPEC.md`), specjalizacje stacji (`map_data.gd`, `market_system.gd`), reputację (`ship_simulation.gd`, `save_system.gd`), nowe kontrakty (`FRAGILE`/`SALVAGE`/`COMBAT` w `station_dock.gd`), działko kinetyczne `[X]` + `scripts/world/combat_system.gd` (trajektoria, odrzut, limit amunicji, crafting w `panel_workshop.gd`, zakup w `panel_station.gd`) oraz ekran `GAME OVER` (`ship_hud.gd`).
- `[EDYTOR MAPY]` Dodano narzędzie `[4] EDYTUJ` i panel inspektora w `map_editor.gd` (edycja nazwy, specjalizacji, pozycji, orbity, kąta, promienia, masy i koloru obiektów + zapis do `system_map.json`).
- `[BALISTYKA & WALKA]` Dodano pełną grawitację SOI na pociskach (`combat_system.gd`) i w linii celowania (`world_renderer.gd`), kolizje z planetami/asteroidami/gwiazdą, zmniejszono hitboxy i skalę wrogów oraz dodano wrogom uniki i strzelanie z wyprzedzeniem (lead-targeting).
- `[FAIR PLAY & TEMPO 1x]` Przebudowano ruch wrogów na pełną fizykę newtonowską (obrót RCS + ciąg główny w przód, bez strafe'a), dodano 3 klasy wrogów (`SCOUT-DRONE`, `PIRAT-RAIDER`, `CORVETTE-MK2`), bezpieczną strefę stacji przed aggro oraz dopasowano tempo `1x` (`thrust_force`, `fuel_burn_rate`, rzadsze awarie `180–420 s`, prędkość `km/s` w HUD).
- `[GRAFIKI HD]` Wygenerowano i zaimportowano w Godocie 8 unikalnych planet HD (`planet_mercury..neptune.png`), grafiki bojowe (`enemy_drone.png`, `projectile_slug.png`, `turret_kinetic.png`) oraz kadłuby HD `SKIFF-1` (`720×360`) i `HAULER-MK2` (`864×432`). Zaktualizowano `docs/ASSETS_SPEC.md`.
- `[WARP, RADAR & TEMPO PODRÓŻY]` Zsynchronizowano Time Warp dla całego świata (`combat_system`, `npc_traffic`, skanowanie wraków w `station_dock.gd`), dodano przybliżoną strefę poszukiwań dla misji `SALVAGE`/`COMBAT` poza zasięgiem radaru (`world_renderer.gd`), wykrywanie bliskiego przelotu pocisku przez wroga (`combat_system.gd`) oraz spowolniono wizualny przelot w `1x` przy zachowaniu szybkiego obrotu RCS.
- `[ORBITA KSP-STYLE]` Zastąpiono prostą linię lotu pełną trajektorią grawitacyjną (`world_renderer.gd`) ze znacznikami `PE` (Periapsis), `AP` (Apoapsis), `KOLIZJA`, wektorami `PROGRADE`/`RETROGRADE` oraz dodano autopilot `[V] SAS` (`ship_view.gd`, `panel_cockpit.gd`).
- `[KOLIZJE & PASEK CZASU]` Dodano zderzenia z planetami/gwiazdą `SOL` (`GAME OVER` przy dużej prędkości, odbicie + `-25 HP` przy niskiej) i automatyczny zrzut Time Warp do `1x` w strefie blisko powierzchni (`ship_view.gd`) oraz nowy panel sterowania czasem w prawym górnym rogu (`1x`, `<<`, `>>`, wskaźnik) w `ship_hud.gd`.
- `[FAZA 13.5 & 14]` Dodano zegar/kalendarz zsynchronizowany z Time Warp (`ship_simulation.gd`, `save_system.gd`), zwijany log zdarzeń MMO w lewym dolnym rogu (`ship_hud.gd`), do 4 aktywnych kontraktów + `panel_journal.tscn/.gd` (`[J]`) oraz wieloetapowe procedury naprawcze na 5 kartach systemów (`repair_system_stepped()`). Zaktualizowano `ARCHITECTURE.md`, `IDEAS.md` i `README.md`.
- `[POPRAWKI UI & NPC]` Naprawiono błąd ładowania `panel_journal.gd` (duplikat `UiTheme`) i odświeżanie wierszy, dodano podświetlanie wszystkich aktywnych stacji kontraktowych na mapie (`world_renderer.gd`), niszczenie statków NPC (`-20 REP` + natychmiastowy respawn w `npc_traffic.gd` i `combat_system.gd`) oraz neutralny panel skrótów do 8 systemów statku pod zegarem w prawym górnym rogu (`ship_hud.gd`).
- `[REPAIR PLAN BUG-01..14]` Wdrożono wszystkie 14 poprawek z `docs/repair_plan.md`: reset bezpiecznika po `TestCircuit`, zapis/odczyt `SystemNode` i wrogów `COMBAT` + migrację zapisów w `save_system.gd`, kolizje wewnątrz sub-kroków warp i dokładną integrację `extra_dt`, zamrożenie statku w edytorze `[F2]`, wieloetapową naprawę `engine_01` i `mining_01`, cooldown awaryjnego chłodzenia, usunięcie debugowego `SYMULUJ SPALENIE`, cache w `panel_cargo.gd`, zapis mapy do `user://system_map.json`, pełny zestaw 12 sond multimetru, usunięcie `nowy-projekt-gry/`, kotwice okien modalnych oraz pasek HP/alert dla trafionych NPC.
- `[KSIĘŻYCE, MERKURY & AUDIO EXPANSE]` Dodano 11 największych księżyców Układu Słonecznego z własnymi orbitami, SOI i kolizjami (`system_map.json`, `map_data.gd`, `world_renderer.gd`, `ship_view.gd`, `combat_system.gd`), przeniesiono teksturę Księżyca do `moon_luna.png` i przestylowano `planet_mercury.png` pod Merkurego (ciepły brązowo-szary krzemian bez księżycowych mórz) oraz wdrożono proceduralny Autoload `AudioManager` (`scripts/core/audio_manager.gd`) z dźwiękami w stylu *Hard Sci-Fi / The Expanse* (pętle silnika, RCS, kokpitu, lasera + SFX railgun, bezpiecznika, dokowania, alarmu, uderzeń) i suwakiem głośności w Opcjach.
- `[FRAKCJE EXPANSE & AUDIO FIX]` Usunięto pętlę szumu/buczenia tła i naprawiono ciągły dźwięk RCS (syk gra tylko przy realnej pracy dysz `rcs_firing`). Dodano 3 frakcje z *The Expanse* (`UN`, `MCR`, `OPA`) przypisane kanonicznie do stacji (`system_map.json`, `map_data.gd`), osobną reputację frakcji (`ship_simulation.gd`, `save_system.gd`) wyświetlaną w Dzienniku `[J]` oraz wrogie zachowanie NPC wrogich frakcji (`combat_system.gd`, `npc_traffic.gd`, `world_renderer.gd`).
- `[PŁATNE TANKOWANIE]` Wyłączono darmowe automatyczne tankowanie po zadokowaniu (`station_dock.gd`) i dodano przyciski `TANKUJ +25%` oraz `DO 100%` w Terminalu Stacji (`[B] -> SERWIS`) z ceną zależną od rynku `H2` i reputacji frakcji.
- `[ROADMAPA]` Rozbudowano roadmapę o Fazy **16–20** (3 tiery awarii, `BUS A`/`BUS B` + bateria awaryjna, taktylne minigierki naprawcze, seria dostaw `STREAK`, bonusy za styl, rangi pilota, sygnały `SOS`, kontrabanda, odznaczenia i finałowe wydanie 1.0). Ustawiono Fazę 16 jako `ACTIVE`.
- `[FAZA 16]` Wdrożono `fault_tier` (1–3) i propagację kaskadową `Tier 3` (`system_node.gd`, `ship_simulation.gd`, alert w `ship_view.gd`), rozdział zasilania na `BUS A` (napęd/chłodzenie/górnictwo) i `BUS B` (O2/radar/RCS/broń), baterię awaryjną `0–100%` w `panel_breaker_box.gd`, wyświetlanie `TIER` w multimetrze (`panel_workshop.gd`) oraz zapis/odczyt w `save_system.gd`.
- `[FAZA 17]` Wdrożono 4 taktylne minigierki naprawcze: oscyloskop CRT w `panel_radar.gd`, stabilizację termiczną w `panel_reactor.gd`, `hold & release` spawarki/łaty w `panel_cooling.gd` i `panel_life_support.gd` oraz krosownicę pinów w `panel_breaker_box.gd` z diagnostyką w multimetrze (`panel_workshop.gd`). Zaktualizowano `README.md` i `ARCHITECTURE.md`.
- `[FAZA 18]` Wdrożono serię dostaw (`STREAK` `x1.0–x1.5`), bonusy za styl (*Miękkie Dokowanie* `< 12` jedn./s `+30 CR`, *Delikatny Ładunek 100%* `+20%`), 4 rangi pilota z celem krótkoterminowym (`ship_simulation.gd`, `panel_journal.gd`, `panel_station.gd`, `save_system.gd`), losowe sygnały `SOS` / anomalie na radarze (`station_dock.gd`, `world_renderer.gd`) oraz zlecenia kontrabandy między frakcjami (`2×` stawka, ryzyko patrolu w `combat_system.gd`).
- `[GRAFIKI UI]` Wygenerowano, obrobiono i podpięto 13 brakujących grafik *Cassette Futurism* w `assets/sprites/panels/` i `assets/sprites/ui/` (`ui_theme.gd`, `panel_base.gd`, `panel_breaker_box.gd`, `ship_hud.gd`).
- `[FAZA 19 (cz. 1)]` Wdrożono system 10 odznaczeń (`ship_simulation.gd`, `save_system.gd`, triggery w `station_dock.gd`, `ship_view.gd`, `combat_system.gd`, `panel_cargo.gd`, toast w `ship_hud.gd`) oraz 2-zakładkowy Dziennik Misji `[J]` (`ZLECENIA` / `ODZNACZENIA` w `panel_journal.gd` na obudowie `430×448`). Cel długoterminowy zostaje do przemyślenia.
