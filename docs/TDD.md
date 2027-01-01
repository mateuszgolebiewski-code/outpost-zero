\# TDD: OUTPOST ZERO: HAULER \& RIG (Solo Dev / 2D)



> \*\*Silnik:\*\* Godot 4.x (GDScript)  

> \*\*Architektura:\*\* Oddzielenie logiki symulacji (Graph Tick) od widoku (2D + Control Cards)  

> \*\*Pipeline graficzny:\*\* CAD (rzuty prostokątne / rendery) + wektory (Inkscape) / PBR-lite



\---



\## 1. Stos technologiczny (Tech Stack)

\* \*\*Silnik gry:\*\* Godot 4.x (GDScript – szybkie prototypowanie, świetny system UI `Control` i `TextureButton`).

\* \*\*Grafika 2D / Panele:\*\* Elementy hard-surface (obudowy, pokrętła, śruby, zawory) renderowane w rzucie prostokątnym z \*\*SolidWorks / FreeCAD\*\* lub rysowane wektorowo w \*\*Inkscape\*\*.

\* \*\*Audio:\*\* Audacity (obróbka własnych nagrań przełączników, kluczy, wentylatorów) + wbudowany system audio Godota.

\* \*\*Kontrola wersji:\*\* Git + prywatne repozytorium GitHub.



\---



\## 2. Architektura systemów



\### A. Zasada nadrzędna: Separacja Symulacji i UI

Żadna karta panelu (`Control`) nie przechowuje logiki symulacji.

\* \*\*Warstwa Danych/Symulacji:\*\* Działa w tle (Autoload/Singleton `ShipSimulation`).

\* \*\*Warstwa Widoku (Karty):\*\* Subskrybuje sygnały z symulacji (aktualizuje lampki, wskazówki, stany) i wysyła sygnały po interakcji gracza (np. `switch\_toggled(id, state)`).



\### B. Graf instalacji: Elektryka, Hydraulika, Chłodzenie

Zamiast fizyki płynów w każdej klatce (60 FPS), system opiera się na skierowanym grafie (`Node Graph`) aktualizowanym w stałym cyklu (np. co \*\*0.2 s\*\* – `Timer` / `Tick`).



Struktura węzła `SystemNode` (Custom Resource lub klasa GDScript):

\* `id: String` (np. `"fuse\_pump\_01"`)

\* `node\_type: Enum` (`POWER\_SOURCE`, `BREAKER`, `FUSE`, `PUMP`, `COOLER`, `THRUSTER`, `VALVE`)

\* `inputs: Array\[String]` / `outputs: Array\[String]`

\* `health: float` (0.0 – 100.0)

\* `is\_enabled: bool`

\* `voltage\_in: float` / `pressure\_in: float`

\* `fault\_state: Enum` (`OK`, `OPEN\_CIRCUIT`, `SHORT\_CIRCUIT`, `LEAK`, `JAMMED`)



\*\*Propagacja (Tick):\*\* Przejście od źródeł (Reaktor/Bateria) w dół do odbiorników. Awaria przerywa lub degraduje przepływ w poddrzewie.



\### C. System Kart Systemów (Tactile Panels)

\* Każda karta to niezależna scena `.tscn` oparta na węźle `Control` (np. `res://scenes/panels/panel\_breaker\_box.tscn`).

\* Interaktywne kontrolki budowane na bazie:

&#x20; \* `TextureButton` (hebelki, przyciski z podmianą tekstury ON/OFF).

&#x20; \* Customowe `Control` z `\_gui\_input()` (pokrętła, zawory, przeciąganie bezpieczników i zworek).

&#x20; \* `\_draw()` (rysowanie dynamicznych przewodów/zworek, wskazówek manometrów i wykresów giełdowych).



\### D. Fizyka lotu i dynamiczny CoM (2D)

\* Statek to jeden główny `RigidBody2D`.

\* Kontenery ładunkowe są rejestrowane jako struktura danych (`mass\_kg`, `local\_pos`, `locked`).

\* Przy każdej zmianie ładunku przeliczana jest suma mas oraz przesunięcie `center\_of\_mass`.



\### E. Data-Driven Design

\* Parametry modułów, ceny surowców, definicje statków i zleceń trzymane zewnętrznie w \*\*JSON\*\* lub \*\*Godot Custom Resources (`.tres`)\*\*.

\* Zero hardcodowania wartości balansowych w skryptach.



\---



\## 3. Opcjonalny Co-op (Przyszłość)

\* W razie rozbudowy o multiplayer: wykorzystanie \*\*Godot High-Level Multiplayer API\*\* w modelu \*Server-Authoritative\*.

\* Eksport jako \*Headless Linux Server\* do uruchomienia w kontenerze Docker na VPS.



\---



\## 4. Roadmapa (Vertical Slice – MVP Solo)



1\. \*\*Etap 1: Fundamenty (1 tydzień)\*\*

&#x20;  \* Inicjalizacja projektu Godot 4 + repozytorium Git.

&#x20;  \* Struktura folderów (`/scenes`, `/scripts`, `/data`, `/assets`).

&#x20;  \* Podstawowa klasa `SystemNode` i pętla `Tick` (testowana w konsoli `print`).

2\. \*\*Etap 2: Pierwsza interaktywna karta (2 tygodnie)\*\*

&#x20;  \* Scena `panel\_breaker\_box.tscn` (proste grafiki placeholderowe).

&#x20;  \* Klikalny hebelek, gniazdo bezpiecznika (wymiana spalonego na nowy), kontrolka LED i dźwięk kliknięcia.

3\. \*\*Etap 3: Przekrój statku i lot 2D (2 tygodnie)\*\*

&#x20;  \* Prosty widok przekroju 2D łączący się z kartą rozdzielni.

&#x20;  \* Minimalny lot 2D z bezwładnością i jedną stacją do zadokowania.

4\. \*\*Etap 4: Pierwsza pełna pętla (2–3 tygodnie)\*\*

&#x20;  \* Prosty kontrakt (przewiezienie kontenera -> losowa usterka na trasie -> naprawa na karcie -> rozładunek -> zakup bezpiecznika).

