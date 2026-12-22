# Morze Nucącej Trawy: plan biomu

> **Wygląd od 2026-12-22:** obowiązuje [Styl_graficzny.md](Styl_graficzny.md). Szkic nastroju i paleta powstały wcześniej, w starym wyglądzie: układ mapy i zasady gry zostają, wygląd trzeba dopasować do kadrów wzorcowych i pokazać autorowi od nowa. Kraina dostaje jeden kolor rządzący i jeden akcent.

Notatka z 2026-12-19. **Plan zaakceptowany 2026-12-19 („Akceptuję, rób szkic”). Szkic nastroju gotowy do oceny, w grze nie ma jeszcze nic.** Opiera się na [Biomy_etapy.md](Biomy_etapy.md) (sekcja 8), [Biomy_brainstorm.md](Biomy_brainstorm.md) (sekcja 8) i [Potwory_i_rosliny_brainstorm.md](Potwory_i_rosliny_brainstorm.md). Nazwy w grze po angielsku.

Szczegółowo rozpisany jest etap 1 „Pieśń Traw”. Etapy 2 i 3 są zarysowane, bo w Szczytach każdy etap dostawał własny plan dopiero po skończeniu poprzedniego.

## Szkic nastroju (2026-12-20, czeka na ocenę autora)

Rendery: `art/source/sketches/grass_*.png` i `grass_9_wave.gif`. Skrypt: `tools/blender/grass_sea_sketch.py` (cała scena powstaje w skrypcie, osobnego `.blend` nie ma). To szkic, nie modele do gry. Stwory są tylko orientacyjnymi bryłami, właściwe szkice będą w planie etapu 1.

| Plik | Co pokazuje |
|---|---|
| `grass_1_pad_day.png` | widok z lądowiska: Iglice po lewej, stado i Walking Mesa po prawej, niska łąka z kwiatami |
| `grass_2_inside.png` | środek trawy z kamery gry (4,5 m za farmerem, to samo pole widzenia): czubki zasłaniają ziemię, źdźbła między kamerą a farmerem leżą |
| `grass_3_reading.png` | czytanie trawy z góry: ślad farmera, po lewej bruzda Furrowera, szeroka droga stada, niska łąka |
| `grass_4a_before_hum.png`, `grass_4b_the_hum.png` | ten sam kadr przed porywem i w jego szczycie: widać trzy Stillreedy, grzebień Furrowera i znajdźki |
| `grass_5_spires.png` | Kamienne Iglice, farmer na półce wijącej się wokół skały, Puffseedy |
| `grass_6_walking_mesa.png` | Walking Mesa z zagajnikiem i żarzącym się szwem pod spodem |
| `grass_7_night.png` | noc: fala wiatru niesie światło po trawie |
| `grass_8_overview.png` | mapa 400 × 400 m z góry: Iglice, Mesa z jej drogą, strumienie, stada, łąki, cztery skały areny |
| `grass_9_wave.gif` | The Hum przechodzi przez trawę i odsłania ukryte kępy |

**Wnioski ze szkicu:**
- Kamera gry działa przy trawie 2,4 m, jeśli kładzie się pas o szerokości ok. 2 m między nią a farmerem. W ruchu sprawdzi to dopiero próba techniczna.
- Leżąca trawa ma wciąż ok. 1 m grubości i przykrywa małe przedmioty. Znajdźki muszą więc unosić się nad nią albo świecić (w szkicu wiszą na 1,3 m).
- W kadrze jest 200–350 tys. źdźbeł. To punkt wyjścia do pomiaru w grze, nie zmierzona wydajność.
- Ruchomy GIF powstał przed podniesieniem znajdziek, więc ich na nim nie widać.

**Wznowienie renderu** (z katalogu projektu, PowerShell):

```powershell
& "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/grass_sea_sketch.py
```

Na końcu można dopisać `-- pad mesa` (tylko wybrane widoki). `$env:SKETCH_FAST = "1"` przed komendą daje szybki podgląd.

**Po akceptacji:** próba techniczna trawy (krok 2 z „Kolejności robienia”).

## Jak powstawały poprzednie poziomy i co z tego bierzemy

Kolejność była zawsze ta sama: szkic nastroju w Blenderze → mapa testowa w grze bez stworzeń → plan rozgrywki ze szkicami stworzeń → budowa w 6–7 krokach, każdy ze zrzutami i testem. Między etapami była akceptacja autora.

- **Las:** grzybnia jako ślad, `SpawnDirector`, teren losowany przy każdej wyprawie.
- **Bagna:** „czytanie wody”. Z wyglądu podłoża wiadomo, jak się po nim idzie. Tutaj tak samo czyta się trawę.
- **Szczyty:** `BiomeTerrain`, generator detali z ziarna, wspólny wiatr, jedna mapa dla wszystkich trzech etapów. Tutaj też jedna mapa wystarczy na trzy etapy.

Późniejsze uwagi autora, które obowiązują od początku:
- nic nie prowadzi do bossa,
- stworzenia są obce, nie ziemskie, i nie wyglądają jak maszyny, a rośliny nie mają twarzy,
- każdy wróg ma mały czuły punkt ([Wrogowie_zasady.md](Wrogowie_zasady.md)),
- mapa ma co najmniej 300–400 m boku, dużo szczegółów i wszystko się rusza.

## Największa różnica: trawa wyższa od farmera

Dotąd trawa była ozdobą. Tutaj zasłania widok, zapamiętuje ślady i zdradza stworzenia, więc **gra musi wiedzieć, gdzie trawa stoi, a gdzie leży**.

**Propozycja: mapa trawy.** Siatka co 1 m na cały teren trzyma wysokość trawy, to, jak mocno jest położona, i (na etap 3) ogień oraz popiół. Czytają ją i skrypty, i shader, więc to, co widać, zgadza się z zasadami.

Obecna mapa odcisków (`TrailMap`) nie wystarczy: obejmuje tylko okno 64 m wokół gracza, gaśnie po 10 s i jest tylko na karcie graficznej. Zostaje do drobnych śladów stóp.

| Ryzyko | Jak je ograniczamy |
|---|---|
| Kamera tonie w trawie. Jest ok. 2,8 m nad ziemią, 4,5 m za farmerem | trawa ma ok. 2,4 m, czyli kamera jest tuż nad czubkami; źdźbła między kamerą a farmerem kładą się w shaderze. W trawie kamera może się też lekko unosić |
| Nie widać farmera ani celu | kładzie się też trawa w promieniu ok. 1,5 m od niego |
| Wydajność: mapa 400 × 400 m gęstej trawy | trzy warstwy: blisko prawdziwe źdźbła, dalej mniej i szerszych, w oddali falująca „skorupa” na wysokości czubków. Źdźbła są bryłami bez przezroczystości |
| Przeskok między warstwami | wspólny wzór fali i koloru we wszystkich warstwach, źdźbła wtapiają się w skorupę stopniowo |
| Gracz się gubi | iglice i Walking Mesa wystają ponad trawę; słup światła i znacznik latarni już są w grze |
| Niesprawiedliwe ataki z ukrycia | każdy atak z trawy widać wcześniej po jej ruchu; reżyser nie wypuszcza stwora bliżej niż 25 m |

Cel jak w Szczytach: co najmniej 60 kl./s na GTX 1050 w 1920 × 1080. To największe ryzyko całego biomu, dlatego próba techniczna jest przed mapą testową.

## Etap 1 „Pieśń Traw”

### Nastrój: „srebrna fala”

- **Paleta (propozycja sprzed nowego stylu):** turkusowo-srebrna trawa z fioletowym cieniem u nasady, różowo-złote niebo, jasne skały iglic. Ciepły bursztyn zostaje dla zagrożeń.
- **Kontrast:** Las jest zamknięty, Bagna mleczne, Szczyty pionowe. Tu jest ogromne niebo i horyzont, ale przy ziemi nic nie widać.
- **Wszystko się rusza:** porywy idą przez trawę długimi pasami, nasiona lecą z wiatrem, stada przesuwają się w oddali, cienie chmur płyną po stepie.
- **Noc:** czubki źdźbeł świecą, a fala wiatru niesie światło po horyzont. Dotknięta trawa rozbłyska, więc twój ślad też świeci.
- **Nucenie:** gra daje zdarzenie i siłę dźwięku zależną od wiatru. Samo nagranie robi autor. Każda informacja z dźwięku jest też widoczna.

### Główna zasada: trawa ukrywa wszystkich

1. **W stojącej trawie** stworzenia cię nie widzą dalej niż z 6 m, ale ty też ich nie widzisz.
2. **Kto się rusza, ten kładzie trawę.** Bruzda zdradza stwora, a twój ślad zdradza ciebie.
3. **Ścieżki zostają** do końca wyprawy. Po wydeptanej idzie się pełną prędkością, przez stojącą ×0,8.
4. **The Hum:** co 60–90 s przez mapę idzie wielki poryw. Zapowiada go srebrna linia na horyzoncie i narastające nucenie (4 s). Potem trawa leży przez ok. 6 s i **widać wszystko: łupy, stwory i ciebie**.

Rytm etapu: skradaj się, czekaj na poryw, rozejrzyj się, wybierz drogę.

Wiatr jest zagrożeniem i okazją, ale nigdy nie wskazuje bossa.

### Czytanie trawy

| Co widać | Co to znaczy | Liczby na start |
|---|---|---|
| wysoka, faluje z wiatrem | kryjówka, nic blisko | ×0,8 prędkości |
| leży pasem | ktoś tędy przeszedł: ty, stado albo drapieżnik | ×1 |
| bruzda, która się wydłuża | Furrower płynie pod trawą | uskok w bok |
| kępa, która **nie** kładzie się w porywie | Stillreed udaje trawę | strzał z daleka |
| niska, jasna łąka | otwarte miejsce, widać cię z daleka | ×1 |
| trawa drży w miejscu, w kółko | stado stoi obok | nie strzelać |

### Mapa

400 × 400 m, łagodne fale wzgórz do ok. 12 m. Ok. 65% to wysoka trawa, reszta to niskie łąki, skały i dwa płytkie strumienie. Układ losowany, obracany i odbijany z ziarna.

- **Lądowisko:** niska łąka na pagórku, skąd widać całe morze trawy.
- **Kamienne Iglice** (mini-biom A): 5–7 skalnych wież o wysokości 20–45 m, co najmniej 100 m od lądowiska. Na trzy da się wejść półkami naokoło. Na górze wiatr, gniazda i widok na wszystkie bruzdy na mapie.
- **Walking Mesa:** wędrujące wzgórze z zagajnikiem na grzbiecie, ok. 40 m długości. Idzie powoli przez mapę i zostawia szeroką, wydeptaną drogę. Da się na nie wejść, a na grzbiecie leży projekt Whistle Lure. To główny punkt orientacyjny.
- **Krąg Grzmotu:** arena bossa o promieniu ok. 32 m, porośnięta trawą, z czterema niskimi skałami. Bez drogowskazów.
- **3 stada Thunderherd** na stałych, losowanych trasach.

Upadek z wysoka boli, jak w Szczytach (powyżej 7 m, 3 Kondycji za metr), bo są tu iglice. Przy Przebudzeniu 50 i 75 porywy są częstsze, a trawa ciemnieje. Przy 100 planeta się broni jak wszędzie.

### Rośliny i obiekty

| Nazwa | Wygląd | Rola |
|---|---|---|
| **Humgrass** | wstęgi skręcone w śrubę, pusta rurka w środku, świecący czubek | główna trawa, nuci |
| **Puffseed** | kłębek świecących włókien na cienkiej łodydze, ciągnie w górę | zerwany na iglicy: jeden wolny opad z wysokości, potem znika |
| **Windharp Reed** | pęk cienkich pustych łodyg z napiętymi błonami | przy strumieniach, drga przed porywem |
| **Tumble Crown** | koronkowa kula, toczy się z wiatrem | złapana daje 2–3 losowe nasiona |
| **Mortar Pod** | zwinięty strąk na trzech łukowatych łodygach | strzela łukiem, gdy biegniesz obok; cień pokazuje miejsce upadku (12) |
| iglice, głazy, porosty, dywan mchu u nasady trawy | z generatora | wypełnienie, osłony |

### Stworzenia

Reżyser ma zwykłe zasady (limit 12, poza kamerą, +2 Przebudzenia za zabicie). Sposób pojawienia się: **trawa rozchyla się od środka** i zaczyna się bruzda. Liczby są na start, do strojenia.

| Stworzenie | Życie | Koszt | Plan ciała i ruch | Co robi | Jak sobie radzić | Czuły punkt |
|---|---|---|---|---|---|---|
| **Furrower** (2–3) | 30 | 5 | płaski klin z rzędami rzęsek, płynie pod trawą; widać tylko bruzdę i grzebień | okrąża, bruzda zawraca, potem szarża w linii (14) | uskok, wyjście na niską łąkę | świecący węzeł za klinem |
| **Stillreed** (1–3) | 35 | 6 | pęk sztywnych łodyg na korzeniach-szczudłach, w środku pulsujący rdzeń | stoi jak kępa, z 3 m rozwija się i tnie wokół (16) | wypatrzeć w porywie, strzelać z daleka | rdzeń między łodygami |
| **Skein** (1, elita) | 70 | 14 | trzy unoszące się worki splecione nicią, dryfuje nad trawą | świeci 1 s, rzuca lepką nić i przyciąga do siebie, potem dusi (5/s) | strzał przecina nić, dash zrywa | splot między workami |
| **Springcoil** (stadka 4–8) | 5 | otoczenie | zwinięta wstęga, rozpręża się i leci łukiem | wyskakuje spod nóg i zdradza twoją pozycję wrogom w promieniu 20 m | iść wolno | – |
| **Thunderherd** (stado 5–7) | 220 | stałe | dwa wielkie łuki nóg, a między nimi napięta błona-bęben; każdy krok to głuchy grom; ok. 3,5 m | spokojne; trafione lub przestraszone pędzą i tratują wszystko (25), także wrogów | iść ich śladem, celowo spłoszyć na wrogów | świecący szew błony |

Springcoil nie jest wrogiem, więc nie potrzebuje czułego punktu.

### Spirewing Roc (mini-boss, opcjonalny, Iglice)

Nie ptak: trzy długie żagle z żebrami wokół pionowego trzonu. Wisi na wietrze jak latawiec, a pod spodem ma pęk chwytnych wici. Rozpiętość ok. 7 m. Znajoma jest jedna rzecz: pikuje jak drapieżny ptak. Życie 340, czuły punkt to jasny pierścień u nasady żagli.

1. **Faza 1, porwanie.** Cień rośnie 1,5 s, potem pikuje. Złapanego unosi ok. 25 m i puszcza. Ratuje **Puffseed** albo 3 dashe, zanim wzniesie się wysoko. Sam upadek boli (ok. 54), ale nie zabija zdrowego farmera.
2. **Faza 2 (poniżej 50%), wichura.** Siada na iglicy i podmuchami zdmuchuje z półek. Przed każdym składa żagle i odsłania pierścień.

**Nagroda:** projekt **Glider** i **Roc Vane** ×2.

W opisie biomu przed porwaniem ratuje glider, ale jest on dopiero nagrodą za tę walkę. Dlatego w walce ratuje rosnący obok Puffseed.

### Thunderhoof, the Herd Bull (boss, 2 fazy)

Największy z Thunderherd, ok. 6 m: trzy łuki nóg zamiast dwóch, podwójna błona-bęben, na grzbiecie grzebień z pękniętych płyt. Życie 650 (jak Bogmaw Elder, też krąg I).

1. **Faza 1, szarże w trawie.** Cofa się w wysoką trawę i znika, słychać tylko grom. Tor zdradza kładąca się trawa. Trafienie: 22 i odrzut. Zwabiony na skałę staje ogłuszony na 3 s. Każda szarża kładzie trawę na stałe, więc kryjówek ubywa wam obu.
2. **Faza 2 (poniżej 50%), stampeda.** Bębni błoną (2 s, szew odsłonięty, ×2) i przywołuje stado: pas o szerokości 14 m przez całą arenę (30). Chroni skała. Pomiędzy falami szarżuje krócej i szybciej.

**Nagroda:** nasiona **Humming Corn** ×4, **Thunder Crest** (trofeum), odblokowanie etapu 2. Latarnia ląduje na arenie.

### Przedmioty

| Co | Skąd | Co daje |
|---|---|---|
| **Hay** (surowiec) | suche kępy, 10–14 na mapę, przytrzymane E | ściółka na grządkę: jedno podlanie starcza na 2 cykle |
| **Reed Pipe** (surowiec) | Stillreed (40%), Windharp Reed | Whistle Lure |
| **Roc Vane** (surowiec) | Spirewing Roc | Glider |
| **Whistle Lure** | projekt na Walking Mesa; warsztat: 3 Reed Pipe + 1 Hay | rzucony gwiżdże 6 s i odciąga stwory w promieniu 25 m |
| **Glider** | projekt od Roca; warsztat: 2 Roc Vane + 4 Hay | przytrzymany skok w powietrzu: wolny lot, The Hum unosi w górę. Działa na każdej wyprawie |
| **Humming Corn** (uprawa) | Thunderhoof | obca kolba z pustych rurek, nuci na wietrze; kilka obok siebie gra akord |
| **Corn Chowder** (danie) | 2 Humming Corn | stojąca trawa nie spowalnia przez całą wyprawę |

Przesunięte względem brainstormu:
- **Siano jako pasza:** w bazie nie ma jeszcze zwierząt, dlatego na razie jest ściółką.
- **Mower Head:** w bazie nie ma wysokiej trawy do koszenia. Wraca, gdy będzie po co kosić.
- **Echo Seed:** do etapu 2, gdzie dźwięk staje się główną zasadą.

## Etapy 2 i 3: zarys

Obie warstwy wchodzą na tę samą mapę, jak w Szczytach.

| | Etap 2 „Ten, Który Słyszy” | Etap 3 „Pożar Stepu” |
|---|---|---|
| Zasada | hałas: bieg i strzały wołają Hush Stalkera, The Hum maskuje kroki | ogień idzie z wiatrem po mapie trawy, popiół zostaje do końca |
| Mini-biom | Solne Lustro, Brinewalker | Wróżkowy Krąg, Puckle |
| Boss | Hush Stalker Matriarch, 2 fazy | The Burning Choir, 3 fazy |
| Nagrody | Silent Boots, Echo Seed, sól | Firebreak Tool, Stampede Horn, Glimmerfolk |
| Co musi być gotowe już w etapie 1 | porywy o znanym czasie | miejsce na ogień i popiół w mapie trawy, kierunek wiatru w skryptach |

W brainstormie Firebreak Tool jest na poziomie 2, a pożary dopiero na 3. Dostanie się go więc za bossa etapu 2 albo na początku etapu 3.

## Kolejność robienia

1. **Szkic nastroju** w Blenderze (`tools/blender/grass_sea_sketch.py`): widok z lądowiska, środek trawy z kamery gry, czytanie trawy, The Hum przed i po, Iglice, Walking Mesa, noc, mapa z góry, GIF fali. → **akceptacja**
2. **Próba techniczna** na płaskim terenie: trzy warstwy trawy, mapa trawy, kładzenie się źdźbeł przed kamerą, poryw, pomiar klatek. Jeśli kamera albo wydajność zawiedzie, zmieniamy wysokość i gęstość trawy przed dalszą pracą. → **autor przechodzi się po trawie w grze**
3. **Mapa testowa** w grze, tylko w buildzie debug: teren, trawa, Iglice, Mesa, porywy, noc, testy ziaren. Bez stworzeń. → **ocena w grze**
4. **Szkice stworzeń i bossów** z GIF-ami ruchu i osobny plan `Morze_Trawy_etap1.md` z poprawionymi liczbami. → **akceptacja**
5. **Budowa etapu 1** w sześciu krokach, każdy z testem i zrzutami:
   1. ukrywanie w trawie, reżyser, Furrower i Springcoil,
   2. Stillreed, Skein, Mortar Pod, Tumble Crown,
   3. Thunderherd i stampeda,
   4. Walking Mesa, Hay, Whistle Lure,
   5. Puffseed, Spirewing Roc, Glider,
   6. Thunderhoof, Humming Corn i Corn Chowder, baza danych, test całego etapu.

**Gotowe, gdy:** na 200 ziarnach da się dojść z lądowiska do Iglic i areny, a Mesa nie wchodzi na iglice, lądowisko ani arenę. Cały zestaw `tests/run_tests.ps1` przechodzi, a pomiar daje co najmniej 60 kl./s.

## Gdzie to wejdzie w kod

**Nowe pliki** (wzór: Szczyty):
- `scripts/fx/grass_terrain.gd`, `grass_map.gd`, `grass_field.gd`, `grass_details.gd`, `grass_props.gd`, `grass_landmarks.gd`,
- `scripts/world/steppe_gen.gd`,
- `scripts/expedition/grass_expedition.gd`, `wind_gust.gd`, `walking_mesa.gd` i klasy stworzeń,
- `scripts/player/glider.gd`,
- `art/materials/tall_grass.gdshader`, `grass_canopy.gdshader`, `grass_floor.gdshader`,
- `scenes/levels/expedition_grass.tscn`,
- `tests/test_grass`, `test_grass_seeds`, `_grass_shots`, `_grass_bench`.

`wind_gust.gd` liczy porywy z ziarna bez sceny, jak `Whiteout`, żeby test mógł je sprawdzić.

**Zmiany we wspólnych plikach:**
- `scripts/main.gd`, `scripts/ui/expedition_prep.gd`, `scripts/autoload/game_state.gd`: cel „Humming Grass Sea”,
- `scripts/fx/day_night.gd`: niebo i mgła stepu,
- `scripts/fx/shader_globals.gd`, `common.gdshaderinc`: poryw i mapa trawy,
- `scripts/expedition/spawn_director.gd`: grupy i widoczność w trawie,
- `scripts/player/player.gd`: kamera w trawie, Glider,
- `scripts/data/codex.gd`, `recipes.gd`, `meals.gd`, `plant_catalog.gd`: wpisy, przepisy, uprawa.

**Uwaga na wiatr:** kierunek wiatru jest wspólny dla całej gry, a ustawia go dziś tylko teren Szczytów i nikt go potem nie przywraca. Ten biom musi ustawić własny na starcie i oddać domyślny przy wyjściu.

**Praca równoległa:** w tym samym folderze pracują inne sesje, a [Jaskinie Lawowe](Jaskinie_Lawowe_plan.md) zmienią te same wspólne pliki. Kroki 1–2 używają tylko nowych plików. Krok 3 w obu biomach nie powinien iść naraz. Jaskinie też mają wędrującego kolosa (Cinder Island), więc chodzenie po ruchomym grzbiecie robimy raz, dla obu.

## Pytania do autora

1. **Zasada etapu 1:** trawa ukrywa wszystkich, a The Hum co chwilę odsłania. Propozycja: tak.
2. **Mini-biom:** Kamienne Iglice czy Cmentarzysko Olbrzymów? Propozycja: Iglice. Cmentarzysko powtarza Kościany Kurhan z Bagien, a jego nagroda (Bone Meal) jest już w grze.
3. **Walking Mesa:** duży punkt orientacyjny, ale też drogi. Robimy w etapie 1? Propozycja: tak.
4. **Glider:** w brainstormie jest też nagrodą w Lesie Gigantów. Dajemy go tutaj, a tam coś innego? Propozycja: tak.
5. **Roboty:** czy ma tu być ich ślad, np. zarośnięty robot w trawie? Fabuły nie wymyślam. Bez decyzji go nie będzie.
6. **Nazwy:** Furrower, Stillreed, Skein, Springcoil, Thunderherd, Humgrass, Puffseed, The Hum. Zostają na czas szkiców?
