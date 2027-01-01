\# GDD: OUTPOST ZERO: HAULER \& RIG



> \*\*Status:\*\* Wersja 1.0 (Solo Dev / Koncepcja bazowa)  

> \*\*Gatunek:\*\* Symulator inżynieryjny / Logistyka / Hard Sci-Fi  

> \*\*Perspektywa:\*\* Przekrój 2D / Izometria + Interaktywne panele systemów (Diegetic / Tactile UI)  

> \*\*Platforma docelowa:\*\* PC (Windows / Linux / Steam Deck)



\---



\## 1. High Concept i Filary Gry (Design Pillars)



\*\*High Concept:\*\*  

Niezależny inżynier-przewoźnik operuje na rubieżach Pasa Asteroid i opuszczonych sektorów orbitalnych. Przewozisz krytyczne ładunki (reaktory, kontenery magazynowe, części), samodzielnie diagnozujesz i naprawiasz zdezelowane systemy statku na fizycznych, klikalnych panelach sterowniczych oraz handlujesz surowcami na lokalnych giełdach frachtowych.



\*\*Filary Gry:\*\*

1\. \*\*Fizyczność i rzemiosło zamiast magii:\*\* Brak paska naprawy po kliknięciu „E”. Jeśli pada pompa chłodziwa, otwierasz panel rozdzielni, zrzucasz hebelek, sprawdzasz napięcie sondami multimetru, wymieniasz bezpiecznik lub robisz mostek zworką.

2\. \*\*Ciężar decyzji i logistyki:\*\* Masa ładunku realnie zmienia bezwładność i środek ciężkości statku (CoM). Źle rozłożony fracht przeciąża silniki korekcyjne i utrudnia dokowanie.

3\. \*\*Brutalny, ale uczciwy świat:\*\* Zero prowadzenia za rączkę. Schematy blokowe i procedury znajdują się w pokładowym terminalu. Zlekceważenie checklisty przed startem kończy się awarią w próżni.

4\. \*\*Spokojna rutyna z zastrzykiem adrenaliny:\*\* 80% czasu to satysfakcjonująca obsługa maszyny, lot na przyrządach i analiza cen. 20% to opanowywanie krytycznej awarii w trasie.



\---



\## 2. Core Game Loop (Pętla rozgrywki)



\* \*\*Pętla krótka (1–15 min):\*\* Obserwacja wskaźników na przekroju statku -> wykrycie anomalii/usterki -> otwarcie interaktywnej karty modułu -> ręczna diagnostyka i naprawa (hebelki, pokrętła, bezpieczniki, zworki).

\* \*\*Pętla średnia (1–2 godz.):\*\* Przyjęcie zlecenia -> rozłożenie masy w ładowni -> przelot 2D i dokowanie -> rozładunek i wypłata -> serwis statku i zakup części zamiennych.

\* \*\*Pętla długa (Sandbox / Progresja):\*\* Spłata licencji -> rozbudowa własnej stacji warsztatowej i automatyzacji (proste makra alarmowe) -> podejmowanie ekstremalnych kontraktów (strefy promieniowania, uszkodzone wraki).



\---



\## 3. Główne systemy i mechaniki



\### A. Dwie warstwy rozgrywki

1\. \*\*Warstwa Statku (Przekrój 2D / Izometria):\*\* Podgląd całego kadłuba jak na schemacie technicznym. Widoczny rozkład ładunku, wiązki kabli, rury, miejsca wycieków, przegrzania i iskrzenia.

2\. \*\*Warstwa Kart Systemów (Tactile UI):\*\* Kliknięcie w moduł wysuwa metalowy panel z fizycznymi elementami:

&#x20;  \* Przełączniki hebelkowe (z osłonkami zabezpieczającymi).

&#x20;  \* Pokrętła i zawory (regulacja ciśnienia / przepływu).

&#x20;  \* Bezpieczniki topikowe (wyjmowanie spalonego, wkładanie nowego z ekwipunku).

&#x20;  \* Multimetr / sondy (przytykanie do styków w celu odczytu napięcia/rezystancji).

&#x20;  \* Zworki / kable (tymczasowe mostkowanie uszkodzonych linii).



\### B. Nawigacja i Fizyka Lotu (2D)

\* Lot w 2D (widok z góry / mapa orbitalna) z wektorami ciągu i bezwładnością (Newtonian Lite).

\* Dynamiczny środek ciężkości (CoM) obliczany na podstawie pozycji i masy załadowanych kontenerów.

\* Sterowanie: Mysz + klawiatura (karty i zarządzanie) + opcjonalne wsparcie pada / HOTAS do lotu.



\### C. Ekonomia i Rynek Surowców

\* Każda stacja ma własny popyt/podaż na paliwo, stopy metali, elektronikę i części.

\* Terminal pokładowy z prostymi wykresami świecowymi cen (Price Action, wolumen) – możliwość spekulacji na zapasach lub bezpiecznego frachtu.



\### D. Automatyzacja i Własna Baza

\* Prosty system reguł alarmowych na terminalu pokładowym: `IF \[czujnik] \[>/<] \[wartość] THEN \[akcja]`.

\* Możliwość rozbudowy własnego kontenerowego warsztatu i magazynu na orbicie.



\---



\## 4. Kierunek Artystyczny i Audio

\* \*\*Estetyka:\*\* \*Cassette Futurism\* / \*Industrial Hard Sci-Fi\*. Brudna stal, żółto-czarne pasy ostrzegawcze, analogowe zegary, zielone/bursztynowe ekrany CRT/LCD.

\* \*\*Audio:\*\* Metaliczne kliknięcia hebelków, szum wentylatorów, praca pomp, syk zaworów, rezonans kadłuba. Oszczędny industrial/ambient lub surowe gitarowe radio w tle.



\---



\## 5. Zakres i Ograniczenia (Scope \& Anti-Scope)

\* \*\*Tryb:\*\* Single-player (architektura gotowa pod opcjonalny co-op 2–4 graczy w przyszłości).

\* \*\*Anti-Scope (Czego NIE robimy):\*\*

&#x20; \* Brak pełnego 3D, chodzenia FPS i kolizji w wąskich korytarzach.

&#x20; \* Brak dogfightów i rozbudowanej walki kosmicznej.

&#x20; \* Brak setek pustych proceduralnych planet (zamiast tego 1 dopracowany sektor z 6–8 stacjami).

&#x20; \* Brak drzewek RPG typu „+5% do obrażeń” – progresją jest sprzęt, baza i wiedza gracza.

