# Astro Farmer

Roguelite TPP o farmerze-odkrywcy na nieprzyjaznej, obcej planecie. Godot 4.7, GDScript.

## Dokumenty

- [ToDo.md](ToDo.md): plan prac, etapy M0-M5
- [Design_Zywa_Planeta.md](Design_Zywa_Planeta.md): kierunek gry i decyzje projektowe
- [Pomysly_rozszerzen.md](Pomysly_rozszerzen.md): pula pomysłów
- [astro_farmer_rozszerzona_baza_wiedzy.md](astro_farmer_rozszerzona_baza_wiedzy.md): baza wiedzy
- [docs/Muzyka_generowanie.md](docs/Muzyka_generowanie.md): jak powstaje muzyka (SoundCraft + VSCO 2 CE), pułapki, pomiary, katalog utworów
- [docs/Muzyka_zamowienia.md](docs/Muzyka_zamowienia.md): czego gra potrzebuje od czatu muzycznego (muzyka i sample)
- [docs/Biomy_brainstorm.md](docs/Biomy_brainstorm.md): burza mózgów, 15 biomów po 3 poziomy i co w nich odblokować (laboratorium, broń, drony, pojazdy, surowce); tylko pomysły
- [docs/Potwory_i_rosliny_brainstorm.md](docs/Potwory_i_rosliny_brainstorm.md): burza mózgów, 309 pomysłów (stworzenia, rośliny, towarzysze, chwasty): część 1 (wrogowie, plemiona, pułapki, zapylacze, owoce-wzmocnienia) i część 2 (stwory z fantastyki i sci-fi: obcy przyjaciele, horror, kolosy, roje, maszyny, wierzchowce), część 3 (obce wersje prawdziwych zwierząt i roślin), część 4 (towarzysze, przyjaciele z pokonanych bossów, pasożyty i chwasty na farmie) z indeksem biomów; tylko pomysły
- [docs/Biomy_etapy.md](docs/Biomy_etapy.md): „Kroniki Elysium-7”, opis każdego z 45 etapów jak z książki fantasy: dwa kontrastowe mini-biomy na etap (losowane na wyprawę) i rzadkie mini-biomy specjalne (Wiszące Góry, podwodne miasto Gurglingów), z mini-bossami, zalążek bossa (coraz więcej faz), finał z planetą jako 46. bossem, kręgi biomów; tylko pomysły
- [docs/Z_branzy.md](docs/Z_branzy.md): ściągawka „z branży”, czyli jak studia robią produkcję, generatory, shadery, zasoby, optymalizację i kompozycję, z odniesieniami do naszego projektu
- [docs/Postacie_plan.md](docs/Postacie_plan.md): plan postaci i stworzeń (postać wzorcowa, kontrakt postaci, generator, wymiana starych modeli); propozycja do akceptacji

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

Bez długich testów biomów oznaczonych `## @slow` (las, bagno, ziarna bagna; ok. 2 min):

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
| `game_state` | GameState bez sceny: cykle, odkrycia, zasoby, Równowaga, Uwaga, wyprawa (plecak, sukces, porażka), zapis |
| `data` | spójność danych: rośliny, nazwy i ikony przedmiotów, receptury, dania, handel, czy każdy fakt bazy danych da się odkryć, pełny zapis i wczytanie, stare zapisy |
| `world_gen` | ziarna świata (to samo ziarno = ten sam świat), siatka rozsiewu, ProcGen (poziomy szczegółów, materiały), DetailGen, TreeGenerator, horyzont gór |
| `smoke` | kompilacja wszystkich skryptów, wczytanie scen i danych, lekkie sceny w drzewie, istnienie każdej ścieżki `res://` z kodu |
| `ui` | menu główne (Continue, New Game z potwierdzeniem, Settings, przejście do bazy), okno warsztatu (karty, stany, robienie, czy karty mieszczą się w oknie) |
| `farm_loop` | sadzenie, podlewanie, wzrost, zbiór, Honeybell, Bone Meal, Rice Paddy, Rice Bowl |
| `machines` | dron nawadniający z dokiem, traktor z siewnikiem, Mushroom Log |
| `base_defense` | Uwaga planety, najazdy, obrońcy, warsztat, nawóz, płot, rytuał powrotu i raport |
| `progress` | baza danych i poziom 2 łąki, kuchnia, mutacje, Mgielnik, Pyłkowiec, Chrupiki |
| `controls` | siatka, bieg i dash, pistolet, zdrowie stworzeń, druga ręka, plecak, latarka, dzień i noc |
| `expedition` | łąka: drapieżnik, ogłuszenie, pułapka, burza, porażka, ewakuacja, powrót |
| `settings` | głośność, pełny ekran, menu pauzy |
| `audio` | każde zdarzenie dźwiękowe ma pliki, tła, muzyka, kroki |
| `loading` | ekran wczytywania i zmiana sceny |
| `forest` (@slow) | Grzybowy Las: teren, reżyser, stworzenia, halucynacje, wioska i handel, Rot Shepherd, Puffking |
| `marsh` (@slow) | Bagna Mgieł na stałym ziarnie (inna mapa: `-- seed=123` przy ręcznym uruchomieniu): teren, olbrzymy, pijawki, stworzenia, Głębiny, Waders, Bonepicker, Bogmaw Elder |
| `marsh_seeds` (@slow) | generator bagien na 30 ziarnach (ręcznie: `-- seeds=200 from=1`) |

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

Ekran wczytywania (`LevelLoader` i pikselowa roślinka `PixelSprout`, `scripts/ui/`): przy każdej zmianie poziomu (menu, baza ↔ wyprawa) zamiast szarego ekranu rośnie roślinka z nazwą celu. Test bez okna oraz przejścia w prawdziwej grze (baza → łąka, bagno, las → baza na zapisie testowym; zrzuty `art/source/sketches/loading_ingame_*.png`, czasy w konsoli; `-- only=meadow` tylko łąka):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/test_loading.tscn
```

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . --windowed --resolution 1600x900 res://tests/_loading_shots.tscn
```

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
- 1-9 / kółko: wybór narzędzia (1-5 nasiona, 6 konewka, 7 nawóz, 8 płot, 9 dron nawadniający).
- LPM: użyj (sadź, podlej, napełnij konewkę, nawóź, postaw słupek albo dok drona).
- E: zbierz / zabierz słupek lub dok drona / wsiądź do traktora / warsztat / komputer w chatce (baza danych) / drzwi wyprawy.
- W traktorze: WASD jazda, LPM opuszcza i podnosi siewnik (sadzi nasiona z wybranego slotu i zbiera dojrzałe uprawy pasem 3 pól), E wysiada, +/- głośniej i ciszej (muzyka startuje bardzo głośno).
- F8 przesuwa zegar o 2 godziny, F9 następny cykl, F10 nowa gra (debug).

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

- Napisy w grze są po angielsku i krótkie. Dokumenty są po polsku.
- **Najpierw szkic, potem wdrożenie:** każda nowa rzecz widoczna w grze zaczyna się od szkicu do akceptacji (rysunek 2D albo bryła w Blenderze z renderem).
- Modele: Blender, potem `.glb` w `art/models/`. Źródła `.blend` leżą w `art/source/`.
