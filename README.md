# Astro Farmer

Roguelite TPP o farmerze-odkrywcy na nieprzyjaznej, obcej planecie. Godot 4.7, GDScript.

## Dokumenty

- **[docs/Styl_graficzny.md](docs/Styl_graficzny.md): jak ma wyglądać gra (decyzja finalna z 2026-12-22). Czytaj przed każdą pracą nad czymś, co widać.**
- [ToDo.md](ToDo.md): plan prac, etapy M0-M5
- [Design_Zywa_Planeta.md](Design_Zywa_Planeta.md): kierunek gry i decyzje projektowe
- [Pomysly_rozszerzen.md](Pomysly_rozszerzen.md): pula pomysłów
- [docs/Pomysly_notatnik.md](docs/Pomysly_notatnik.md): notatnik surowych pomysłów z rozmów, z datą i oznaczeniem, co jest decyzją
- [astro_farmer_rozszerzona_baza_wiedzy.md](astro_farmer_rozszerzona_baza_wiedzy.md): baza wiedzy
- [docs/Muzyka_generowanie.md](docs/Muzyka_generowanie.md): jak powstaje muzyka (SoundCraft + VSCO 2 CE), pułapki, pomiary, katalog utworów
- [docs/Muzyka_zamowienia.md](docs/Muzyka_zamowienia.md): czego gra potrzebuje od czatu muzycznego (muzyka i sample)
- [docs/Biomy_brainstorm.md](docs/Biomy_brainstorm.md): burza mózgów, 15 biomów po 3 poziomy i co w nich odblokować (laboratorium, broń, drony, pojazdy, surowce); tylko pomysły
- [docs/Potwory_i_rosliny_brainstorm.md](docs/Potwory_i_rosliny_brainstorm.md): burza mózgów, 309 pomysłów (stworzenia, rośliny, towarzysze, chwasty): część 1 (wrogowie, plemiona, pułapki, zapylacze, owoce-wzmocnienia) i część 2 (stwory z fantastyki i sci-fi: obcy przyjaciele, horror, kolosy, roje, maszyny, wierzchowce), część 3 (obce wersje prawdziwych zwierząt i roślin), część 4 (towarzysze, przyjaciele z pokonanych bossów, pasożyty i chwasty na farmie) z indeksem biomów; tylko pomysły
- [docs/Biomy_etapy.md](docs/Biomy_etapy.md): „Kroniki Elysium-7”, opis każdego z 45 etapów jak z książki fantasy: dwa kontrastowe mini-biomy na etap (losowane na wyprawę) i rzadkie mini-biomy specjalne (Wiszące Góry, podwodne miasto Gurglingów), z mini-bossami, zalążek bossa (coraz więcej faz), finał z planetą jako 46. bossem, kręgi biomów; tylko pomysły
- [docs/Z_branzy.md](docs/Z_branzy.md): ściągawka „z branży”, czyli jak studia robią produkcję, generatory, shadery, zasoby, optymalizację i kompozycję, z odniesieniami do naszego projektu
- [docs/Mrozne_Szczyty_szkic.md](docs/Mrozne_Szczyty_szkic.md): szkic czwartego biomu (Mroźne Szczyty, etap 1): mapa 400 × 400 m, czytanie gór, Parujące Źródła, zamarznięty robot, śnieżyca na szczycie; zaakceptowany, wersja testowa w grze (Frost Peaks, build debug)
- [docs/Mrozne_Szczyty_etap1.md](docs/Mrozne_Szczyty_etap1.md): plan rozgrywki etapu 1 Szczytów (wychłodzenie, stwory, Steamtusk, kocury, nagrody); zaakceptowany, w grze
- [docs/Mrozne_Szczyty_etap2.md](docs/Mrozne_Szczyty_etap2.md): plan rozgrywki etapu 2 Szczytów „Zamieć i Lawina” (zamiecie, lawiny od hałasu, cienki lód, lodospady, Frostskater, Echoveil, Dolina Kryształowych Golemów z Prism Wardenem, boss Avalanche Matron, nagrody); zaakceptowany, w grze (Frost Peaks, poziom II)
- [docs/Mrozne_Szczyty_etap3.md](docs/Mrozne_Szczyty_etap3.md): plan rozgrywki etapu 3 Szczytów „Noc Polarna” (trzeszczący lodowiec, tunele, Thawborer, Rimeweaver, Arka w Lodowcu z The Mimic Crew, Hjaltar, Cryo Rifle, Cryo Pylon); zrobiony w grze 2026-12-19
- [docs/Postacie_plan.md](docs/Postacie_plan.md): plan postaci i stworzeń, wersja 2: kosmiczny język stworów, farmer jako postać wzorcowa (sylwetka i ruch), kontrakt postaci, generator, wymiana starych modeli; wyniki etapu 0 (spis postaci, pomiar budżetu)
- [docs/Postacie_kontrakt.md](docs/Postacie_kontrakt.md): kontrakt postaci (wersja 1), czyli zasady dla każdego modelu postaci i stwora: nazwy kości z profilu humanoida, poza T, gniazda `Socket_*`, budżety, pliki, reguły walidatora i wyjątki starszych modeli

## Uruchomienie

Otwórz `project.godot` w Godot 4.7 i naciśnij F5 (gra startuje od menu: Continue / New Game). Albo z terminala:

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path .
```

## Testy

Wszystkie testy headless, każdy w osobnym procesie Godota, z podsumowaniem (ok. 5 min):

```powershell
./tests/run_tests.ps1
```

Bez długich testów biomów oznaczonych `## @slow` (las, bagno, Szczyty i ich ziarna; ok. 2 min):

```powershell
./tests/run_tests.ps1 -Quick
```

Wybrane testy (nazwa pliku bez `test_`):

```powershell
./tests/run_tests.ps1 -Only farm_loop,marsh
```

Inne przełączniki: `-Import` (najpierw import zasobów, np. po dodaniu modeli poza edytorem), `-Timeout 600` (limit na test w s), `-Godot <ścieżka do *_console.exe>` (domyślnie zmienna `GODOT` albo `D:\Programy\Godot`). Logi: `%TEMP%\AstroFarmer-tests\<test>.log`.

Test przechodzi, gdy Godot kończy się kodem 0, w logu jest `TESTY OK`, nie ma linii `  FAIL ` ani błędów skryptów i silnika (`SCRIPT ERROR`, `ERROR:`) przed końcem testu. Pomijane są tylko błędy atrapy renderera w trybie headless i wycieki przy zamykaniu. Nowy test: plik `tests/test_<nazwa>.gd` (+ scena `.tscn` z tym skryptem, jeśli potrzebne autoloady), wypisuje `  ok   ...` / `  FAIL ...`, na końcu `TESTY OK` i `quit(0/1)`; runner znajduje go sam.

| Test | Co sprawdza |
|---|---|
| `game_state` | GameState bez sceny: cykle, odkrycia, zasoby, Równowaga, wyprawa (plecak, sukces, porażka), zapis |
| `data` | spójność danych: rośliny, nazwy i ikony przedmiotów, receptury, dania, handel, czy każdy fakt bazy danych da się odkryć, pełny zapis i wczytanie, stare zapisy |
| `world_gen` | ziarna świata (to samo ziarno = ten sam świat), siatka rozsiewu, ProcGen (poziomy szczegółów, materiały), DetailGen, TreeGenerator, horyzont gór |
| `smoke` | kompilacja wszystkich skryptów, wczytanie scen i danych, lekkie sceny w drzewie, istnienie każdej ścieżki `res://` z kodu |
| `ui` | menu główne (Continue, New Game z potwierdzeniem, Settings, przejście do bazy), okno warsztatu (karty, stany, robienie, czy karty mieszczą się w oknie) |
| `farm_loop` | sadzenie, podlewanie, wzrost, zbiór, Honeybell, Bone Meal, Rice Paddy, Rice Bowl |
| `machines` | dron nawadniający z dokiem, traktor z siewnikiem, Mushroom Log |
| `base_defense` | najazdy, obrońcy, warsztat, nawóz, stare zapisy z płotem i z Uwagą planety, rytuał powrotu i raport |
| `progress` | baza danych i poziom 2 łąki, kuchnia, mutacje, Mgielnik, Pyłkowiec, Chrupiki |
| `controls` | siatka, bieg i dash, pistolet, zdrowie stworzeń, druga ręka, plecak, latarka, dzień i noc |
| `expedition` | łąka: drapieżnik, ogłuszenie, pułapka, porażka, ewakuacja, powrót |
| `danger` | Danger: poziom co 5 minut, +15% obrażeń (cios, pocisk, chmura), stała siła w walce z bossem, posiłki, brak burzy i limitu czasu; pilnuje też, żeby atak nowego wroga nie omijał mnożnika |
| `settings` | głośność, pełny ekran, menu pauzy |
| `audio` | każde zdarzenie dźwiękowe ma pliki, tła, muzyka, kroki |
| `loading` | ekran wczytywania i zmiana sceny |
| `characters` | kontrakt postaci: walidator modeli z `art/models/chars/` i starszych modeli z wyjątkami, sam walidator na modelu testowym, komponent `CharacterVisual`, farmer v1 przez `PlayerAnimatorV1` (to samo drzewo animacji), farmer v2 przez `PlayerAnimator` (stany na klipach UAL, akcje, modyfikatory, siedzenie z klipu) |
| `character_motion` | manekin farmera na animacjach UAL (każda ścieżka trafia w kość, ruch na wzrost manekina), stopy na terenie (płasko, zbocze 20°, schodek), patrzenie z granicami, kości sprężyste; farmer v2 (UAL, 8 łańcuchów sprężystych, gniazda) i jego warstwy ruchu (prędkości i fazy klipów kroku, długość kroku, synchronizacja trucht-sprint, kroki w miejscu, pochylenie, zmęczenie, przysiad, celowanie w biegu w bok) i na graczu (start i stop biegu z klipów, bieg w bok przy celowaniu) |
| `forest` (@slow) | Grzybowy Las: teren, reżyser, stworzenia, halucynacje, wioska i handel, Rot Shepherd, Puffking |
| `marsh` (@slow) | Bagna Mgieł na stałym ziarnie (inna mapa: `-- seed=123` przy ręcznym uruchomieniu): teren, olbrzymy, pijawki, stworzenia, Głębiny, Waders, Bonepicker, Bogmaw Elder |
| `marsh_seeds` (@slow) | generator bagien na 30 ziarnach (ręcznie: `-- seeds=200 from=1`) |
| `peaks` (@slow) | Mroźne Szczyty na stałym ziarnie (inna mapa: `-- seed=123`): teren, szlak do kotła, tarasy źródeł, robot, detale, łączność od lądowiska, gruby śnieg, lód, upadek, noc i zorza; etap 1: wychłodzenie i źródła ciepła, Thermal Pepper (zrywanie, jedzenie, rzut), reżyser i pękający śnieg, Shardskipper, Gale Piper, Cagefrond, Driftroller, żyły Frost Core, wejście na robota, Insulated Suit, Steamtusk z gejzerami, uprawy z warunkiem sąsiada, Ember Stew, boss Rimecat Pride z Hoarfrost, nagrody i etap 2 |
| `peaks_seeds` (@slow) | generator Szczytów na 20 ziarnach (ręcznie: `-- seeds=100 from=1`) |
| `peaks2` (@slow) | Szczyty II (etap 2): poziom na biom, Dolina w terenie i osiągalna, zamiecie (logika, mgła, osłona, Echoveile i owinięcie), lawiny (napięcie od hałasu, fala, zasypanie i dashe, osłona za skałą, zwały, trafianie stworów), cienki lód z rampą, lodospady i wspinaczka, Frostskater (lód, żagiel), Prism Warden (odbijanie, rezonans od drzewa, tupnięcie, faza 2, nagrody), lodowa hala i Avalanche Matron (głaz w wici, miech, ryk i lawina przez wylot, młode, sople, nagrody, etap 3), Snowglass Lily z dala od Heater Blooma, Harfa w najeździe, Clearsight Tea (inna mapa: `-- seed=123`) |
| `peaks3` (@slow) | Szczyty III (etap 3): teren pod lodem (tunele, linie, Arka osiągalna), przesunięcie lodowca, serak, Rimeweaver i sieć, Thawborer, przejście Hjaltara i wnęki, Arka, The Mimic Crew, Cryo Rifle, Hjaltar (4 fazy), Cryo Pylon |

Pojedynczy test bez runnera:

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/test_marsh.tscn
```

Zrzuty z gry z Bagien Mgieł (stałe ziarno terenu, dzień i noc; zapis do `art/source/sketches/marsh_ingame_*.png`; otwiera okno gry na ok. minutę):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --windowed --resolution 1600x900 res://tests/_marsh_shots.tscn
```

Porównanie jakości tymi samymi kadrami (argumenty po `--`: `only=2,4`, `aa=smaa|msaa2|off`, `ssr=off`, `tag=nazwa`):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --windowed --resolution 1600x900 res://tests/_marsh_shots.tscn -- only=2,4 aa=smaa tag=smaa
```

Pomiar wydajności Bagien Mgieł (czas GPU i CPU klatki w kilku ujęciach, z wyłączaniem po kolei mgły, odbić, cieni, wygładzania i grup modeli; z `-- quick` na końcu tylko całość we wszystkich ujęciach, ok. 30 s; góry tła mierzone zawsze: bez gór, bez ich mgły i chmur i bez każdego pasma osobno; stały świat, więc ten sam układ gór):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --windowed --resolution 1600x900 res://tests/_marsh_bench.tscn
```

Modele otoczenia Bagien Mgieł (`art/models/marsh/*.glb` i arkusz podglądu) i szkic nastroju bagna (rendery `art/source/sketches/marsh_*.png`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -P tools/blender/marsh_props.py
```

Modele stworzeń bagna do gry (`art/models/marsh/razorwing.glb`, `puffer_frog*.glb`, `toxin_gland.glb`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/marsh_creatures.py
```

Bonepicker i nagrody z kroku 6 (`art/models/marsh/bonepicker_fly.glb`, `bonepicker_perch.glb`, `bone_nest.glb`, `old_bones.glb`, `bone_meal.glb`, `honey.glb` i uprawa `art/models/plants/honeybell.glb`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/marsh_bonepicker.py
```

Bogmaw Elder i nagrody z kroku 7 (`art/models/marsh/bogmaw.glb` z osobną żuchwą `Jaw`, `bogmaw_tooth.glb`, `rice_paddy.glb`, `rice.glb`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/marsh_bogmaw.py
```

Szkice etapu 1 bagien (stworzenia, Bonepicker, Bogmaw Elder, Przystań, przedmioty, Głębiny; rendery `art/source/sketches/marsh_stage1_*.png`). `SKETCH_FAST=1` renderuje szybko, a po `--` można podać arkusze (`creatures bonepicker bogmaw pier items deep`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/marsh_stage1_sketch.py -- bonepicker bogmaw
```

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -P tools/blender/mist_marsh_sketch.py
```

Zrzuty z gry z Mroźnych Szczytów (stałe ziarno, kadry jak w szkicu: dolina, czytanie gór, szlak o zmierzchu, źródła, robot, śnieżyca, noc, widok z góry; etap 1: 9 wychłodzenie, 10 ciepła szczelina, 11 krzak Thermal Peppera, 12 stwory, 13 pułapki i Driftroller, 14 wejście na robota (`only=14` pokazuje kolizje), 15 Steamtusk, 16 boss; `art/source/sketches/peaks_ingame_*.png`; po `--`: `only=1,5`, `seed=N`):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . --windowed --resolution 1600x900 res://tests/_peaks_shots.tscn
```

Zrzuty z gry z Mroźnych Szczytów II (etap 2: 20 Dolina i Warden, 21 hala z zewnątrz, 22 hala w środku, 23 stok pod nawisem, 24 cienki lód, 25 lodospad, 26 zamieć z Echoveilem; po `--`: `only=20,22`, `seed=N`):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . --windowed --resolution 1600x900 res://tests/_peaks2_shots.tscn
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . --windowed --resolution 1600x900 res://tests/_peaks3_shots.tscn
```

Pomiar wydajności Mroźnych Szczytów (czas GPU i CPU w 5 ujęciach, z wyłączaniem mgły, cieni, detali po rodzajach, robota i źródeł, pogody, gór i shadera ziemi; `-- quick`: tylko całość):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --windowed --resolution 1920x1080 res://tests/_peaks_bench.tscn
```

Zamarznięty robot do gry (`art/models/peaks/robot.glb`, ta sama bryła co w szkicu, źródło `art/source/peaks_robot.blend`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_robot.py
```

Modele etapu 1 Mroźnych Szczytów do gry (`art/models/peaks/*.glb` i uprawy `art/models/plants/heater_bloom.glb`, `thermal_pepper.glb`; geometria z zaakceptowanych szkiców, materiały ze szkiców podmienia `PeaksProps.apply`; po `--` nazwy, np. `rimecat hoarfrost`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_models.py
```

Modele etapu 2 Mroźnych Szczytów do gry (stwory, Warden i golem, drzewo Songglass, Matrona z częściami do animacji, młode, nawis, filar hali, lodospad, głazy, przedmioty, Harfa, uprawa `art/models/plants/snowglass_lily.glb`; po `--` nazwy, np. `avalanche_matron`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_models2.py
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_models3.py
```

Szkice planu etapu 1 Mroźnych Szczytów (stwory wg zasad wyglądu v2: Shardskipper, Gale Piper, Cagefrond, Driftroller, Puffmite, Steamtusk, kocury Rimecat z matką Hoarfrost, przedmioty; rendery `art/source/sketches/peaks_stage1_*.png` i GIF-y ruchu `peaks_stage1_6_*.gif`; po `--` arkusze: `creatures steamtusk cats items gifs`, `only=shard,piper,cat,tusk`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_stage1_sketch.py -- cats
```

Szkice planu etapu 3 Mroźnych Szczytów (Thawborer, Rimeweaver, The Mimic Crew: skorupy i prawdziwa postać, Hjaltar na lodzie, w locie i przy wdechu, przedmioty, kadry lodowca, tunelu, Arki, korytarza, sali reaktorów, areny i kry; rendery `art/source/sketches/peaks_stage3_*.png`, źródło `art/source/peaks_stage3_sketch.blend`; `SKETCH_FAST=1` szybko; po `--` arkusze: `creatures mimic hjaltar items places` albo pojedyncze kadry: `glacier tunnel ark corridor reactor arena floes`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_stage3_sketch.py -- hjaltar arena
```

Szkice planu etapu 2 Mroźnych Szczytów (Frostskater, Echoveil, młode Matrony, Prism Warden z drzewem Songglass i śpiącym golemem, Avalanche Matron, przedmioty, kadry stoku lawinowego, Doliny i lodowej hali; rendery `art/source/sketches/peaks_stage2_*.png`; po `--` arkusze: `creatures warden matron items places`; `SKETCH_FAST=1` szybko):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_stage2_sketch.py -- matron
```

Szkic Mroźnych Szczytów (teren z mapy wysokości jak w grze, rendery `art/source/sketches/peaks_*.png` + `peaks_9_spindrift.gif`, źródło `art/source/frost_peaks.blend`; `SKETCH_FAST=1` szybko; po `--` widoki: `valley reading ledge springs robot summit night overview spindrift`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/frost_peaks_sketch.py -- valley robot
```

Modele olbrzymów Mire Titan do gry (`art/models/marsh/titan_0..2.glb` + `titan_*.json` z danymi kolizji; korzenie buduje gra):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/marsh_titan_models.py
```

Same olbrzymie drzewa Mire Titan (widok z góry i kadry `marsh_9..12_titan_*.png`; bryła w `tools/blender/marsh_titans.py`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/mist_marsh_sketch.py -- overview titan_roots titan_walk titan_branch titan_night
```

Animacje farmera Idle, Run, Sprint, Jump i Dash (proceduralne; stopy w biegu bez ślizgania przy prędkościach z `player.gd`) liczy skrypt Blendera; zapisuje `art/source/player.blend` i eksportuje `art/models/player.glb` (stare wersje zostają w pliku jako `*_old`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b art/source/player.blend -P tools/blender/player_locomotion.py
```

Modele maszyn farmy (dron, dok, traktor) i ikonę drona buduje skrypt Blendera:

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -P tools/blender/machines_models.py
```

Odsłuchownia dźwięków (klik = odsłuch, Use = wybór, Save zapisuje `audio/sfx/picks.json`):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . res://tests/sound_board.tscn
```

Muzykę menu („Star Rodeo”) składa skrypt z SoundCraft i biblioteki VSCO 2 CE (`D:/Audio/VSCO-2-CE`); po zmianie nut w skrypcie:

```bash
python tools/audio/star_rodeo.py
```

Test dźwięku:

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/test_audio.tscn
```

Podgląd wszystkich roślin we wszystkich etapach (osobny zapis, nie rusza gry; Tab przełącza kamerę):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . res://tests/showcase.tscn
```

Zrzut jednej uprawy w dzień i nocą (`art/source/sketches/crop_<id>_day.png`, `_night.png`; `shot=rice_paddy` pokazuje poletka ryżu):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . --windowed --resolution 1600x900 res://tests/showcase.tscn -- shot=honeybell
```

Generatory obiektów z ziarna (`ProcGen`, `scripts/world/`): drzewa i krzewy (`AlienTree`), skały (`RockGen`: głazy, iglice, gniazda kryształów), drzewa-grzyby (`MushroomGen`), góry tła (`MountainGen`: tarasowy szczyt, grań kryształowych iglic, łuk albo pierścień, muszla; dwa pasma z przerwami i punktami orientacyjnymi stawia `MountainRange` na horyzoncie bazy, łąki, Grzybowego Lasu i Bagien Mgieł, inne w każdym świecie i biomie; w gęstej mgle lasu i bagna góry mają własną, rzadszą mgłę `day_fog`, a od `detail_fog` tańszy shader bez niewidocznego detalu). W scenach stawia je `TreeScatter` (drzewa, krzewy) i `GenProp` (sceny `scenes/levels/props/rock*.tscn`, `crystal_cluster.tscn`, `tree_mushroom.tscn`, `tree_cone.tscn` = spiralna sosna, `tree_lantern.tscn` = drzewo-latarnia). Detale lasu i bagien, Shelfcapy i kępy w jaskiniach robi `DetailGen` (przez `ForestProps.mesh` / `MarshProps.mesh`). Laboratorium: jeden obiekt na obrotnicy; N / B ziarno, S rodzaj, D dzień / noc, W wiatr, kółko myszy przybliża. Z `-- shots` szkice drzew (`trees_gen3_*.png`), z `-- props` szkice skał, grzybów i krzewów (`gen_*.png`), z `-- details` detale lasu i bagien (`DetailGen`) obok starych modeli (`details_*.png`), z `-- rest` sosna, drzewo-latarnia, Shelfcapy i ściany jaskiń obok starych modeli (`rest_*.png`), z `-- mountains` góry obok starego `mountain.glb` (dzień i noc), panorama z bazy oraz góry w lesie i na bagnie z farmerem: mgła środowiska, mgła gór i noc (`mountains_*.png`; po `--` np. `only=terrace,pano,forest,marsh`):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . res://tests/tree_lab.tscn
```

Zrzuty drzew w grze (baza i łąka, dzień i noc, z kl./s w konsoli; `art/source/sketches/trees_ingame_*.png`; po `--` np. `levels=base,meadow,forest,marsh`, las z Shelfcapami i jaskinią; `mountains=off` bez gór, do pomiaru wczytywania; kadry horyzontu gór: `20_base`, `21_meadow`, `22_forest` z areny, `23_marsh` ze szczytu Kościanego Kurhanu):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . --windowed --resolution 1600x900 res://tests/_tree_shots.tscn
```

Pomiar generatorów (czas, trójkąty na poziom szczegółów, powtarzalność ziarna):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://tests/_tree_timing.gd
```

Profil wczytywania poziomu: każdy plik zależności sceny, `_ready` każdego węzła i pierwsze klatki (`level=base|meadow|forest|marsh`; `from=base` mierzy przejście jak w grze; `pre=a.gd,b.gd` mierzy po kolei wskazane skrypty, np. klasy, które wciąga skrypt):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --windowed --resolution 1600x900 res://tests/_load_profile.tscn -- level=meadow from=base
```

Graf zależności skryptów: które klasy kompilują się przy wczytaniu sceny i przez jaki łańcuch odwołań trafiają tam skrypty lasu i bagna:

```bash
python tools/gd_deps.py .
```

Arkusze postaci (etap 0 planu postaci, [docs/Postacie_plan.md](docs/Postacie_plan.md)): line-up skali wszystkich postaci obok farmera i ich sylwetki (`art/source/sketches/chars_0_lineup_*.png`, `chars_1_silhouette_*.png`; postacie budowane klasami z gry), w konsoli spis wymiarów, trójkątów, materiałów i kości; potem stwory z kamery gry w 5, 15 i 30 m na bagnie i w lesie, w dzień i w nocy (`chars_2_*.png`). Po `--`: `lineup` albo `distance`, `sheets=meadow,forest,marsh,bosses`:

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . --windowed --resolution 1920x1080 res://tests/_char_shots.tscn
```

Pomiar budżetu postaci: do 100 kopii Thornbacka ze szkieletem i animacją przed kamerą na bagnie (czas GPU i CPU, trójkąty, wywołania rysowania; przy 30 i 100 także bez animacji, bez cieni i bez szkieletu):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --windowed --resolution 1920x1080 res://tests/_char_bench.tscn
```

Szkice kosmicznych stworów (etap 1 planu postaci): 6 ról na nieziemskich planach ciała, line-up w dzień i w nocy, sylwetki „dziś / propozycja” i GIF-y ruchu (`art/source/sketches/alien_*`; po `--`: `lineup night silhouettes gifs`, `only=muncher,puffer,...`; `SKETCH_FAST=1` szybki podgląd; GIF-y składa ffmpeg):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/alien_sketch.py
```

Szkic nowego hełmu farmera (3 warianty nieprzezroczystej, mniejszej bańki z wizjerem obok obecnej, kapelusz bez zmian; otwiera `player.blend`, ale go nie zapisuje; wynik `art/source/sketches/helmet3_*.png`):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio art/source/player_before_bubble.blend -P tools/blender/helmet_sketch.py
```

Hełm farmera w grze (bańka z bursztynowym wizjerem, kapelusz niżej; bańka z `tools/blender/chars/helmet.py`). Zapisuje `player.blend` (kopia sprzed zmiany: `art/source/player_before_bubble.blend`) i eksportuje `player.glb`; można uruchamiać wiele razy, wynik ten sam. Po zmianie animacji farmera (`player_locomotion.py`) hełm zostaje w `player.blend`:

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio art/source/player.blend -P tools/blender/player_helmet.py
```

Szkic wariantów sylwetki farmera (studium proporcji: skalowanie kości w pozie A, warianty dziś / A krępy / B smukły / C uroczy; otwiera `player.blend`, nie zapisuje go; wynik `art/source/sketches/farmer_sil_1_views.png`, `farmer_sil_2_black.png`, wzrost w konsoli):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio art/source/player.blend -P tools/blender/farmer_silhouette_sketch.py
```

Nagranie ruchu farmera (etapy 2 i 4c): 14 ujęć ze stałym czasem gry i udawanymi klawiszami (bieg, sprint, zawrócenie, łuk, bieg w bok, skok, dash, Idle, obrót w miejscu, strzały w biegu, bieg w bok i tyłem z celowaniem, zbocze, brodzenie) do `art/source/sketches/farmer_motion_*.gif`, w konsoli ślizganie stóp na ujęcie. Model jak w grze (farmer v2; `farmer=v1` stary, `tag=v2` dopisek do nazw GIF-ów). Mysz jest przechwytywana na czas nagrania (ok. 10 min); `only=run_side,wade_side` nagrywa wybrane ujęcia, `time=0.93 tag=night` nocą, `gif=0` same klatki bez GIF-ów (do porównań przed zmianą i po niej), `shots=0` sam pomiar ślizgania (ok. 1 min, `farmer=v1` mierzy stary model, `clips=ual` farmera v2 na klipach kroku z UAL, do porównania A/B; `trace=1` każda próbka stojącej stopy):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --windowed --resolution 960x540 --fixed-fps 30 res://tests/_farmer_motion.tscn -- out=<katalog_klatek>
```

Test przenoszenia animacji Quaternius UAL na farmera (retargeting Godota przy imporcie przez `SkeletonProfileHumanoid`; testowa kopia farmera, gra używa `player.glb` bez zmian). Konfiguracja: mapy kości, kopia farmera, opcje importu; dwa razy z importem pomiędzy, bo kopia dostaje swój `.import` przy pierwszym imporcie:

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/retarget/_setup_retarget.tscn
```

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import
```

Nagranie: farmer z własną animacją, farmer z UAL i manekin UAL obok siebie, 10 ruchów do `art/source/sketches/retarget_*.gif` (`only=idle,jog` wybrane):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --windowed --resolution 960x540 --fixed-fps 30 res://tests/retarget/_retarget_test.tscn -- out=<katalog_klatek>
```

Kontrakt postaci ([docs/Postacie_kontrakt.md](docs/Postacie_kontrakt.md)). Zrzut profilu humanoida Godota (nazwy, rodzice i osie kości) dla budowniczego szkieletu w Blenderze, do `tools/blender/chars/humanoid_profile.json` (po zmianie wersji Godota):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://tests/_dump_humanoid_profile.gd
```

Manekin testowy farmera (szkielet z kontraktu w proporcjach A, bryły manekina, plecak, kapelusz i rurka na kościach sprężystych, gniazda; sprawdzony kontraktem przed eksportem): `art/models/chars/farmer/mannequin_a.glb`, `art/source/mannequin_a.blend`, podgląd `art/source/sketches/mannequin_a_views.png`:

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup -noaudio -P tools/blender/mannequin.py
```

Szkic nowego farmera (etap 4a): trzy warianty detalu na szkielecie z kontraktu w proporcjach A (części w `tools/blender/chars/farmer.py`), arkusze `art/source/sketches/farmer2_1_views.png` i `farmer2_2_close.png`, w konsoli trójkąty i materiały; `FAST=1` szybszy podgląd:

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup -noaudio -P tools/blender/farmer_v2_sketch.py
```

Nowy farmer, wariant B (etap 4b): model do gry na szkielecie z kontraktu (jedna siatka, 6 materiałów, kości sprężyste plecaka, kapelusza, rurki, chustki, anteny i sakw, gniazda), sprawdzony kontraktem przed eksportem; `art/models/chars/farmer/farmer_b.glb`, `art/source/farmer_b.blend`, podgląd `art/source/sketches/farmer_b_views.png` i `farmer_b_close.png`. Potem opcje importu (niżej):

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup -noaudio -P tools/blender/farmer_v2.py
```

Opcje importu każdego modelu w `art/models/chars/` (mapa kości 1:1 do profilu, szkielet `GeneralSkeleton`, kolor w wierzchołkach we wszystkich materiałach); po nowym modelu z Blendera: `--import`, ta scena, `--import`:

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/_setup_char_imports.tscn
```

Własne klipy farmera (bieg w ośmiu kierunkach, chód, start i stop biegu) liczy skrypt Blendera do `art/models/anims/farmer_clips.glb`; `-- podglad=<katalog>` robi zamiast tego arkusze póz. Potem `--import`:

```bash
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b art/source/farmer_b.blend -noaudio -P tools/blender/farmer_clips.py
```

Szkic tych klipów na farmerze obok dzisiejszych z UAL (GIF-y `art/source/sketches/farmer_clips_*.gif`, w konsoli ślizganie samych klipów; `only=run,walk,dirs,shoot,startstop` wybiera ujęcia):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --windowed --resolution 480x270 --fixed-fps 60 res://tests/_clip_sketch.tscn -- out=<katalog_klatek>
```

Postać z kontraktu w grze na terenie Bagien Mgieł (animacje UAL, stopy na terenie, patrzenie, kości sprężyste): chód pod górę na zbocze Kościanego Kurhanu ze stopami na terenie i bez, patrzenie za celem, trucht z zatrzymaniem, kamera krążąca wokół stojącej postaci; `art/source/sketches/<model>_*.gif`, porównanie `<model>_slope_compare.png`, w konsoli prędkość chodu z animacji i ślizganie stóp. `model=farmer_b` nowy farmer (domyślnie manekin), `only=slope_ik,orbit`, `gif=0`:

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --windowed --resolution 960x540 --fixed-fps 30 res://tests/_char_walk.tscn -- out=<katalog_klatek> model=farmer_b
```

Ekran wczytywania (`LevelLoader` i pikselowa roślinka `PixelSprout`, `scripts/ui/`): przy każdej zmianie poziomu (menu, baza ↔ wyprawa) zamiast szarego ekranu rośnie roślinka z nazwą celu. Test bez okna oraz przejścia w prawdziwej grze (baza → łąka, bagno, las → baza na zapisie testowym; zrzuty `art/source/sketches/loading_ingame_*.png`, czasy w konsoli; `-- only=meadow` tylko łąka):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/test_loading.tscn
```

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . --windowed --resolution 1600x900 res://tests/_loading_shots.tscn
```

Odmiany kolorów Bagien Mgieł w grze: `_marsh_shots.tscn -- style=B tag=moodB`, a podczas gry w wersji debug F6. Dawny generator szkiców nastroju jest w historii gita (`tests/_marsh_mood.gd`).

### Ziarna świata

Wszystko, co losowe w świecie, wynika z jednego ziarna (`scripts/world/seeds.gd`): `GameState.world_seed` (losowane przy nowej grze, zapisane w grze) → poziom (baza z ziarna świata, każda wyprawa z ziarna świata i numeru wyprawy) → system (`Seeds.derive(poziom, "trees")`, `"terrain"`, `"caves"`...) → obiekt. Ziarna to hasze nazw, więc nowy system nie przesuwa układu innych. `GameState.new_game(ziarno)` odtwarza konkretny świat (np. w testach). Kształty drzew pochodzą ze stałej puli wariantów na gatunek (wspólnej dla wszystkich światów); ziarno świata decyduje, gdzie i co rośnie. Wygenerowane siatki: `user://gen_cache` (do 400 plików, stare wersje sprzątane).

## Struktura

| Folder | Zawartość |
|---|---|
| `scenes/` | sceny (`levels/` poziomy i biomy, `ui/` interfejs) |
| `scripts/` | skrypty (`autoload/` globalne singletony, np. `GameState`) |
| `data/` | dane gry jako zasoby Godota (`plants/`, `creatures/`) |
| `art/fonts/` | fonty gry (Lato, licencja OFL w `OFL-lato.txt`) |
| `art/materials/` | materiały i shadery (teren: `ground_valley.tres`, `ground_meadow.tres`, pole `tilled.tres`; wzgórza wokół poziomów buduje `scripts/fx/terrain_ring.gd`) |
| `art/models/` | modele do gry (`.glb`): `player.glb` z animacjami, `plants/<id>.glb` (3 etapy wzrostu w jednym pliku), `creatures/`, `buildings/`, `nature/` |
| `art/source/` | pliki źródłowe Blendera (`.blend`) i szkice (`sketches/`); Godot je pomija (`.gdignore`) |
| `audio/` | dźwięk: `sfx/<zdarzenie>/<a\|b\|c>/` (kandydaci, wybór w `sfx/picks.json`), `music/`, źródła i licencje w `LICENSES.md` |
| `tools/` | skrypty pomocnicze poza grą (`audio/build_sounds.py` składa dźwięki z paczek CC0) |
| `tests/` | testy uruchamiane z terminala |
| `docs/` | raporty z playtestów |

## Sterowanie

Ruch jak w Risk of Rain 2:
- WASD ruch, Spacja skok, mysz kamera.
- Ctrl włącza bieg. Bieg trwa, dopóki się ruszasz i nie strzelasz.
- Shift: dash (odnowienie 2 s).
- F gasi i zapala latarkę na hełmie (świeci tylko po zmroku).
- Esc: menu pauzy (Resume, głośność muzyki, efektów i tła, pełny ekran, Main Menu, Quit). Wyjście z wyprawy trzeba potwierdzić, bo przerywa ją jak porażka.
- F11 albo Alt+Enter: pełny ekran / okno (gra startuje na pełnym ekranie).

Doba trwa 10 minut (zegar w lewym górnym rogu). W nocy jest ciemno, a latarka na hełmie świeci tam, gdzie patrzysz.

Gra jest po angielsku i pokazuje jak najmniej tekstu. Obiekt, z którym można teraz coś zrobić, ma żółtą obwódkę.

**Baza** (sadzenie i budowanie na siatce 1×1 m):
- Tab (przytrzymaj): lista magazynu.
- 1-9 / kółko: wybór narzędzia (1-5 nasiona, 6 konewka, 7 nawóz, 8 dron nawadniający, 9 kłoda, pole ryżu, harfa albo pylon).
- LPM: użyj (sadź, podlej, napełnij konewkę, nawóź, postaw dok drona albo kłodę).
- E: zbierz / zabierz dok drona lub kłodę / wsiądź do traktora / warsztat / komputer w chatce (baza danych) / drzwi wyprawy.
- W traktorze: WASD jazda, LPM opuszcza i podnosi siewnik (sadzi nasiona z wybranego slotu i zbiera dojrzałe uprawy pasem 3 pól), E wysiada, +/- głośniej i ciszej (muzyka startuje bardzo głośno).
- F6 na bagnie przełącza styl A / B / C, F8 przesuwa zegar o 2 godziny, F9 następny cykl, F10 nowa gra (debug).
- F7 przełącza model farmera: v2 (nowy) i v1 (stary), do porównania do etapu 4d planu postaci.

**Wyprawa:**
- LPM: przedmiot z paska. 1 pistolet (przytrzymaj = seria), 2 zjedz Voidberry.
- PPM: rzuć to, co masz w drugiej ręce (nasiono Snappera albo Boomshrooma). R zmienia rzucany przedmiot.
- Tab: plecak. Przeciągnij nasiono na rękę PPM; PPM na przedmiocie wyrzuca 1 sztukę, przeciągnięcie do kosza wyrzuca stos.
- E: podnieś / zjedz dziki owoc / nabierz wody z Mglistego źródła / wezwij ewakuację.
- Q: skanuj.

## Narzędzia graficzne

- Blender przez MCP (modele, szkice brył).
- TextureCraft przez MCP: skonfigurowany w `.mcp.json` (czyta cały projekt, zapisuje tylko w `art/`). Claude Code pyta o zgodę przy pierwszym uruchomieniu.

## Sposób pracy

- Wygląd wszystkiego, co widać: tylko według [docs/Styl_graficzny.md](docs/Styl_graficzny.md).
- Napisy w grze są po angielsku i krótkie. Dokumenty są po polsku.
- **Najpierw szkic, potem wdrożenie:** każda nowa rzecz widoczna w grze zaczyna się od szkicu do akceptacji (rysunek 2D albo bryła w Blenderze z renderem).
- Modele: Blender, potem `.glb` w `art/models/`. Źródła `.blend` leżą w `art/source/`.
