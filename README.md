# OUTPOST ZERO: HAULER & RIG

Symulator inżynieryjny i logistyczny 2D (Hard Sci-Fi / *Cassette Futurism*) tworzony w **Godot 4.8 (GDScript)**.

Wcielasz się w niezależnego inżyniera-przewoźnika operującego w skali Układu Słonecznego: zarządzasz bezwładnością statku i środkiem ciężkości ładunku, diagnozujesz oraz ręcznie naprawiasz awarie na panelach systemów, wydobywasz surowce z pól asteroid, handlujesz na giełdzie i rozbudowujesz swoją jednostkę.

---

## Aktualny stan projektu (v0.2.0-beta — Fazy 0–18 ukończone + Odznaczenia z Fazy 19)

* **System gry (`main_menu.tscn` + `SaveManager`):** Menu Główne (*Nowa Gra*, *Wczytaj Grę*, *Edytor Świata*, *Opcje*, *Wyjście*), zapis i odczyt postępów (`user://savegame.json`), konfiguracja opcji (`user://options.json` — liczba NPC `0–20`, precyzyjny suwak częstotliwości awarii `0.00–1.00`) oraz pełna pauza pod `[ESC]`.
* **Rdzeń symulacji (`ShipSimulation`):** Autoload z cyklem `0.2 s` obsługujący graf elektryczny i systemy statku (`reactor_01`, `cooling_01`, `rcs_01`, `life_support_01`, `engine_01`, `radar_01`, `mining_01` oraz obwód `battery_01 -> breaker_01 -> fuse_01 -> pump_01`), HP kadłuba, stopniową degradację uszkodzonych modułów, kredyty, zapasy naprawcze, klasy statków, poziomy modułów, ładunek handlowy i reguły automatyzacji `IF/THEN`.
* **Głęboka inżynieria (Fazy 14–17):** Dwie szyny zasilania (`BUS A` / `BUS B`) i bateria awaryjna (`0–100%`), 3 tiery awarii (`Tier 3` kaskadowe), wieloetapowe procedury naprawcze oraz 4 taktylne minigierki (oscyloskop CRT radaru, krosownica pinów rozdzielni, stabilizacja termiczna reaktora, `hold & release` spawarki przy wyciekach O2/chłodzenia).
* **Pętla dopaminowa i Odznaczenia (Faza 18–19):** Seria dostaw (`STREAK` `x1.0 -> x1.1 -> x1.25 -> x1.5`), bonusy za styl (*Miękkie Dokowanie* `< 12` jedn./s -> `+30 CR`, *Delikatny Ładunek 100%* -> `+20%`), 4 rangi pilota (`Kurier` -> `Legenda Pasa`) z podpowiedzią celu krótkoterminowego w Terminalu `[B]` i Dzienniku `[J]`, losowe sygnały `SOS` / anomalie na radarze (`ELC`/`H2`, czarne skrzynki, zasadzki piratów), kontrabanda między frakcjami (`2×` stawka, ryzyko kontroli patrolu) oraz zakładka **`ODZNACZENIA`** w `[J]` z 10 osiągnięciami i nagrodami `CR`.
* **Panele Tactile UI (Cassette Futurism):** Dedykowane stalowe obudowy paneli (`panel_bg_360x340.png` / `panel_bg_430x448.png`), przemysłowe suwaki (`slider_knob.png`), hebelki (`switch_toggle_on/off.png`), bezpieczniki (`fuse_ok/blown/improvised.png`), zworka (`jumper_wire.png`), diody LED (`led_on/off.png`), pasy ostrzegawcze (`hazard_stripe_tile.png`) oraz atlas 8 ikon systemów (`icon_systems_atlas.png`).
* **Układ Słoneczny, Frakcje *The Expanse* i Audio:** 8 planet HD + 11 największych księżyców (z własnymi orbitami, SOI i kolizjami), frakcje **`UN`**, **`MCR`**, **`OPA`** z osobną reputacją w Dzienniku Misji `[J]`, wrogie zachowanie NPC, płatne tankowanie na stacjach oraz proceduralny `AudioManager` (*Hard Sci-Fi / The Expanse*).
* **Przeciągane okna (Tactile UI, styl *Cassette Futurism*, `1920×1080`):** Dedykowane panele dla rozdzielni, chłodzenia, reaktora, RCS, O2, silnika, radaru, górnictwa (`[G]`), kokpitu (`[K]`), ładowni (`[L]`), dziennika misji (`[J]`), multimetru/warsztatu (`[M]`), automatyzacji (`[U]`) i terminala stacji (`[B]`) — plus panel skrótów systemów pod zegarem i zwijany log zdarzeń MMO.
* **Skala Układu, Grawitacja i Widok Radarowy:** Układ planetarny z masą i grawitacją SOI gwiazdy `SOL` oraz planet, bezpiecznym Time Warpem do `3000x`, sprite'ami 2D (`assets/sprites/`) oraz automatycznym przełączaniem na czytelne ikony radarowe przy dużym oddaleniu kamery (`zoom < 0.08`).
* **Górnictwo (`panel_mining.tscn` + `map_data.gd`):** Proceduralne pola asteroid rudy (`MET`) i szczątków (`ZŁOM`), automatyczny laser wydobywczy bliskiego zasięgu (wyłączający się przy pełnej ładowni) oraz łatanie kadłuba ze złomu.
* **Radar i ruch NPC (`panel_radar.tscn` + `npc_traffic.gd`):** Zasięg radaru zależny od zasilania, wzmocnienia i ulepszenia anteny; statki NPC kursujące między stacjami, widoczne na mapie i liście kontaktów w zasięgu radaru.
* **Giełda i Terminal Stacji (`panel_station.tscn` + `market_system.gd`):** Tablica zleceń (z odświeżaniem ręcznym i okresowym), wykresy cen 4 surowców (`H2`, `MET`, `ELC`, `PRT`), ulepszenia 6 modułów, progresja klas statków (`SKIFF-1` -> `HAULER-MK2` -> `BEHEMOTH-IX`) oraz serwis kadłuba i części.

---

## Sterowanie

### Lot i kamera
* `W` / `S` (lub `↑` / `↓`) — ciąg główny / wsteczny
* `A` / `D` (lub `←` / `→`) — obrót (RCS)
* `Spacja` — automatyczne hamowanie (RCS)
* `V` — tryb SAS (`WYŁ` / `PROGRADE` / `RETROGRADE`) do wejścia na orbitę (`PE`/`AP`)
* `Kółko myszy` — zoom (`< 0.08x` widok radarowy, `>= 1.2x` tryb wnętrza i klikalne hotspoty systemów)
* `Środkowy przycisk myszy (MMB)` — przesuwanie kamery
* `F` — wyśrodkowanie i zablokowanie kamery na statku

### Panele, systemy i stacja
* `LPM` (na podświetlonym module przy zoomie `>= 1.2x`) — otwarcie karty systemu (w tym `RADAR` i `GÓRNICTWO`)
* `K` — karta kokpitu (sterowanie lotem myszką)
* `G` — moduł górniczy i naprawa kadłuba
* `X` — uzbrojenie / rozbrojenie działka kinetycznego (`LPM` strzał w kierunku kursora, odrzut i limit amunicji)
* `L` — panel ładowni (towary, ruda, rozkład `CoM`, przelewanie zapasowego `H2` do baku, wyrzucanie ładunku)
* `J` — Dziennik Misji (lista do 4 aktywnych zleceń, śledzenie celu, porzucanie misji)
* `M` — multimetr i warsztat awaryjny
* `U` — terminal automatyzacji (reguły `IF / THEN`)
* `B` (po zadokowaniu) — Terminal Stacji (zlecenia, giełda, moduły, flota, serwis)
* `E` — zamknięcie otwartych paneli systemowych
* `F1` (lub `[?]` w HUD) — instrukcja pilota / pomoc
* `ESC` — pauza gry / zapis / powrót do Menu Głównego
* `T` — linia predykcji toru lotu
* `,` / `.` (lub `[` / `]`) — Time Warp (`1x`–`3000x`)
* `F2` — edytor mapy (`1` Planeta, `2` Stacja, `3` Asteroida, `4` Edytuj parametry obiektu, `LPM` użyj, `PPM` usuń, zapis/odczyt `data/system_map.json`)

---

## Dokumentacja i strona gry

* [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — pełna mapa plików i odpowiedzialności skryptów/scen
* [docs/ASSETS_SPEC.md](docs/ASSETS_SPEC.md) — specyfikacja wszystkich grafik 2D i plików audio
* [docs/ROADMAP.md](docs/ROADMAP.md) — fazy rozwoju i log zmian
* [docs/GDD.md](docs/GDD.md) & [docs/TDD.md](docs/TDD.md) — dokumentacja projektowa i techniczna
* [web/index.html](web/index.html) — statyczna strona prezentacyjna gry w stylu karty Steam

---

## Uruchomienie i szybki test z CLI

```powershell
.\Godot_v4.8-stable_win64.exe --headless --quit-after 2 --path .
```
