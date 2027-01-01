# ASSETS SPEC: OUTPOST ZERO: HAULER & RIG

> **Cel dokumentu:** Jedno źródło prawdy o wszystkich wymaganych grafikach (2D) i dźwiękach dla projektu.  
> **Zasada utrzymania:** Przy każdym nowym module, obiekcie świata, panelu lub efekcie należy dopisać wymagane assety do odpowiedniej tabeli poniżej.

---

## 1. Standardy techniczne i styl

* **Styl wizualny:** *Cassette Futurism / Industrial Hard Sci-Fi* — brudna, szczotkowana stal (`#2A3032`, `#181C1D`), żółto-czarne pasy ostrzegawcze (`#E0A820`), przetarcia farby, nity, śruby imbusowe, wyblakłe ekrany CRT (zielony `#48E570` / bursztynowy `#FFB830`).
* **Perspektywa:** **2D rzut prostokątny z góry** (statki, stacje, asteroidy) oraz **2D widok czołowy płaski** (panele Tactile UI — idealny pod eksport z FreeCAD / Inkscape). Brak modeli 3D.
* **Format grafik:** `.png` (RGBA, przezroczystość tam gdzie wymagana), rozdzielczość projektowana pod natywne `1920×1080` (skala 1:1 w oknie).
* **Format audio:** `.wav` (44.1 kHz, 16-bit) dla krótkich SFX; `.ogg` (Vorbis) dla pętli tła/silników.

---

## 2. Struktura folderów docelowych

* `assets/sprites/ships/` — kadłuby statków, sloty ładunkowe, płomienie, dysze
* `assets/sprites/world/` — gwiazda, planety, stacje orbitalne, asteroidy, statki NPC
* `assets/sprites/panels/` — tła paneli Tactile UI i elementy interaktywne (hebelki, bezpieczniki, diody, suwaki)
* `assets/sprites/ui/` — ikony HUD, ramki, pasy ostrzegawcze, tło menu głównego
* `assets/audio/sfx/` — pojedyncze efekty dźwiękowe (kliki, alarmy, uderzenia)
* `assets/audio/loops/` — zapętlone dźwięki pracy maszyn i przestrzeni

---

## 3. Statki i elementy lotu (`assets/sprites/ships/`)

| Plik | Wymiary (px) | Cechy wizualne i warianty | Status |
| :--- | :--- | :--- | :--- |
| `ship_skiff_hull.png` | `720×360` (HD) | Mały holownik `SKIFF-1`: kanciasty kadłub przemysłowy, widoczne wnęki na moduły, osłona kokpitu z przodu, żółte pasy na rufie (w świecie rysowane na `180×90` jedn.) | `[x]` (HD `720×360` wgrane) |
| `ship_hauler_hull.png` | `864×432` (HD) | Frachtowiec `HAULER-MK2`: szersza ładownia, podwójne żebrowanie kadłuba, stalowo-niebieskie malowanie | `[x]` (HD `864×432` wgrane) |
| `ship_behemoth_hull.png` | `976×488` (zalecane HD, obecne `244×122`) | Ciężki Rig `BEHEMOTH-IX`: masywny szkielet kratownicowy, grube pancerne płyty, rdzawo-stalowe malowanie | `[x]` (wgrane — do podmiany na HD) |
| `cargo_container_std.png` | `42×28` | Standardowy kontener ISO: pomarańczowo-rdzawy, uchwyty dźwigowe, oznaczenia masy | `[x]` (wgrane i podpięte) |
| `thruster_flame_main.png` | `64×40` | Płomień głównego silnika (biało-błękitny rdzeń, możliwość modulacji koloru przy przegrzaniu) | `[x]` (wgrane i podpięte) |
| `rcs_puff.png` | `24×24` | Krótki obłok gazu manewrowego RCS (półprzezroczysty biało-błękitny) | `[x]` (wgrane i podpięte) |
| `module_mining_laser.png` | `32×32` | Głowica lasera górniczego montowana na burcie statku | `[x]` (wgrane i podpięte) |
| `mining_beam.png` | `64×16` | Wiązka lasera wydobywczego (bursztynowo-pomarańczowy rdzeń) | `[x]` (wgrane i podpięte) |

---

## 4. Świat, stacje i NPC (`assets/sprites/world/`)

| Plik | Wymiary (px) | Cechy wizualne i warianty | Status |
| :--- | :--- | :--- | :--- |
| `star_sol.png` | `512×512` | Gwiazda centralna `SOL` z miękką koroną (przezroczystość na brzegach) | `[x]` (wgrane i podpięte) |
| `planet_rock.png` | `1024×1024` | Fallback dla planet skalistych (kratery, cieniowanie; modulowana kolorem) | `[x]` (wgrane i podpięte) |
| `planet_gas.png` | `1024×1024` | Fallback dla gazowych olbrzymów | `[x]` (wgrane i podpięte) |
| `planet_mercury.png` | `1024×1024` | Merkury: ciemnoszara, mocno pokryta kraterami bez atmosfery (przezroczyste tło RGBA) | `[x]` (wgrane i podpięte) |
| `planet_venus.png` | `1024×1024` | Wenus: gęste kremowo-siarkowe pasy chmur i lekka poświata atmosfery (RGBA) | `[x]` (wgrane i podpięte) |
| `planet_earth.png` | `1024×1024` | Ziemia: niebieskie oceany, zielono-brązowe kontynenty, białe wiry chmur, błękitna otoczka (RGBA) | `[x]` (wgrane i podpięte) |
| `planet_mars.png` | `1024×1024` | Mars: rdzawa powierzchnia, czapy polarne, kaniony i kratery (RGBA) | `[x]` (wgrane i podpięte) |
| `planet_jupiter.png` | `2048×2048` | Jowisz: wyraźne pasy chmur w odcieniach ochry/bieli + Wielka Czerwona Plama (RGBA) | `[x]` (wgrane i podpięte) |
| `planet_saturn.png` | `2048×1200` | Saturn z pierścieniami: złocista tarcza + szerokie pierścienie w poziomie (skala szerokości liczona z proporcji obrazu, RGBA) | `[x]` (wgrane i podpięte) |
| `planet_uranus.png` | `1024×1024` | Uran: gładka blado-błękitna / cyjanowa tarcza lodowego olbrzyma (RGBA) | `[x]` (wgrane i podpięte) |
| `planet_neptune.png` | `1024×1024` | Neptun: głęboki kobaltowy błękit z białymi smugami burzowymi (RGBA) | `[x]` (wgrane i podpięte) |
| `station_outpost.png` | `128×128` | Stacja orbitalna: centralny moduł + 4 ramiona dokujące + lądowisko z krzyżem naprowadzającym | `[x]` (wgrane i podpięte) |
| `asteroid_01.png` .. `03.png` | `128×128` | 3 warianty nieregularnych skalistych asteroid w rzucie z góry | `[x]` (wgrane i podpięte) |
| `ore_asteroid.png` | `128×128` | Asteroida z wyraźnymi bursztynowymi żyłami rudy metali | `[x]` (wgrane i podpięte) |
| `scrap_debris_01.png` | `96×64` | Kanciaste szczątki wraku / blachy do cięcia na złom | `[x]` (wgrane i podpięte) |
| `npc_ship_courier.png` | `48×32` | Sylwetka statku NPC (prosty, czytelny kształt kierunkowy pod znacznik na mapie) | `[x]` (wgrane i podpięte) |

---

## 5. Panele Tactile UI (`assets/sprites/panels/`)

| Plik | Wymiary (px) | Cechy wizualne i warianty | Status |
| :--- | :--- | :--- | :--- |
| `panel_bg_360x340.png` | `360×340` | Blacha stalowa ze śrubami w rogach, lekko przetarte krawędzie, wycięty pasek nagłówka `30 px` | `[ ]` (placeholder `StyleBoxFlat`) |
| `panel_bg_430x448.png` | `430×448` | Większa obudowa terminala stacji (kratki wentylacyjne, nity, ramka CRT) | `[ ]` (placeholder `StyleBoxFlat`) |
| `switch_toggle_off.png` | `48×48` | Metalowy przełącznik hebelkowy w pozycji `OFF` (dół) z cieniem | `[ ]` (placeholder `Button`) |
| `switch_toggle_on.png` | `48×48` | Metalowy przełącznik hebelkowy w pozycji `ON` (góra) | `[ ]` (placeholder `Button`) |
| `fuse_ok.png` | `64×28` | Szklany/ceramiczny bezpiecznik topikowy (cały drucik) | `[ ]` (placeholder `Label`) |
| `fuse_blown.png` | `64×28` | Bezpiecznik spalony (okopcone szkło, przerwany drucik) | `[ ]` (placeholder `Label`) |
| `fuse_improvised.png` | `64×28` | Prowizoryczny bezpiecznik owinięty drutem ze złomu | `[ ]` (placeholder `Label`) |
| `jumper_wire.png` | `96×32` | Krokodylek/zworka mostkująca (gruby czerwono-czarny przewód) | `[ ]` (placeholder `Button`) |
| `led_on.png` / `led_off.png` | `24×24` | Wypukła kontrolka LED (obudowa metalowa + świecąca/zgaszona soczewka) | `[ ]` (placeholder `ColorRect`) |
| `slider_knob.png` | `20×28` | Przemysłowy uchwyt suwaka (przepustnica, pręty reaktora, zawór) | `[ ]` (domyślny `HSlider`) |

---

## 6. UI i Menu (`assets/sprites/ui/`)

| Plik | Wymiary (px) | Cechy wizualne i warianty | Status |
| :--- | :--- | :--- | :--- |
| `menu_bg.png` | `1920×1080` | Tło Menu Głównego (ciemny kosmos + zarys hangaru/stacji w stylu *Cassette Futurism*) | `[x]` (wgrane i podpięte) |
| `hazard_stripe_tile.png` | `64×16` | Powtarzalny pasek ostrzegawczy żółto-czarny do ramek alarmowych | `[ ]` (brak) |
| `icon_systems_atlas.png` | `256×64` | Zestaw 8 ikon `32×32` (elektryka, silnik, RCS, chłodzenie, reaktor, O2, radar, warsztat) | `[ ]` (brak) |

---

## 7. Audio (`assets/audio/`)

### Krótkie SFX (`assets/audio/sfx/`)
| Plik | Format | Opis dźwięku | Status |
| :--- | :--- | :--- | :--- |
| `sfx_switch_click.wav` | WAV | Ciężkie metaliczne kliknięcie hebelka / przycisku | `[~]` (proceduralny `AudioStreamWAV`) |
| `sfx_fuse_blow.wav` | WAV | Trzask łuku elektrycznego i syk przepalanego bezpiecznika | `[ ]` |
| `sfx_alarm_beep.wav` | WAV | Krótki przemysłowy sygnał ostrzegawczy CRT | `[~]` (proceduralny `AudioStreamWAV`) |
| `sfx_dock_clamp.wav` | WAV | Ciężki metaliczny zatrzask zamków dokujących | `[ ]` |
| `sfx_craft_repair.wav` | WAV | Dźwięk klucza/lutownicy przy naprawie lub craftingu | `[ ]` |
| `sfx_mining_drill.ogg` | OGG | Pulsacyjny dźwięk lasera górniczego tnącego skałę/złom (pętla) | `[ ]` |

### Pętle (`assets/audio/loops/`)
| Plik | Format | Opis dźwięku | Status |
| :--- | :--- | :--- | :--- |
| `loop_thruster_main.ogg` | OGG | Niski, głęboki pomruk silnika głównego | `[ ]` |
| `loop_rcs_hiss.ogg` | OGG | Syk sprężonego gazu dysz manewrowych RCS | `[ ]` |
| `loop_cockpit_hum.ogg` | OGG | Cichy szum wentylatorów i elektroniki pokładowej | `[ ]` |

---

## 8. Planowane assety dla kolejnych faz (Faza 13)
* **Faza 13 (Samoobrona kinetyczna i wrogowie):**
  * `assets/sprites/ships/turret_kinetic.png` (`64×64`, wieżyczka działka kinetycznego na burcie statku, RGBA) — `[x]` (wgrane i podpięte)
  * `assets/sprites/ships/projectile_slug.png` (`32×12`, jasny pocisk kinetyczny ze smugą, RGBA) — `[x]` (wgrane i podpięte)
  * `assets/sprites/world/enemy_drone.png` (`64×64`, wrogi dron/pirat w odcieniach czerwieni i grafitu, RGBA) — `[x]` (wgrane i podpięte)
  * `assets/audio/sfx/sfx_railgun_shot.wav` (44.1 kHz WAV, ostry strzał kinetyczny/railgun) — `[ ]`
