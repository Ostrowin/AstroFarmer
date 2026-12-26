# Shadery dla nowych biomów: przewodnik dla agentów

Stan na 2026-12-20. Shadery każdego nowego biomu wdraża agent tego biomu. Ten plik mówi, co jest gotowe, czego nie ruszać i od czego zacząć.

Skąd wiedza: czat „Shader research”, jego notatka [Shadery_research.md](Shadery_research.md) (techniki i pomysły szerzej, adresy źródeł) oraz kod.

Oznaczenia: **[Z]** zmierzone lub obejrzane w grze, **[K]** sprawdzone w kodzie, **[P]** przypuszczenie. Zalecenia dla biomów (punkt 5) to w całości **[P]**: nikt ich jeszcze nie zbudował ani nie zmierzył.

## 1. Zasady

1. **Najpierw szkic.** Każdy efekt, który widać, autor akceptuje na zrzucie przed i po, zanim wejdzie do biomu na stałe.
2. **Własne pliki.** Shadery biomu leżą w `art/materials/` z przedrostkiem biomu: `desert_`, `tidal_`, `canyons_`, `lava_`, `isle_`, `grass_` (albo nazwa podana w planie biomu).
3. **Bez plików tekstur.** Wzory liczy shader z pozycji świata, UV, koloru wierzchołków i szumu. Szum może być w teksturze wygenerowanej w kodzie.
4. **Styl: [Styl_graficzny.md](Styl_graficzny.md)** (decyzja autora z 2026-12-22, finalna): bajkowy film i trzy cechy Raymana 2, czyli grube proste kształty, malowane tekstury i duże plamy koloru. Jeden kolor rządzi krainą, drugi to mały akcent. Bez konturów, bez zdjęciowych tekstur, bez poświaty na wszystkim. Kadry wzorcowe: `art/source/look_frames/img/FA_M.jpg`, `MA_M.jpg`, `FO_M.jpg`, `PE_M.jpg`; shader malowania w scenach próbnych: `art/source/look_frames/godot_src/paint.gdshader`. Szkice sześciu nowych krain powstały przed tą decyzją, w starym wyglądzie.
5. **Pliki wspólne:**
   - **Wygląd** (`Stylize`, `ColorGrade`, `Clouds`, światło, niebo i mgła w `DayNight`, wspólne shadery z listy niżej) zmienia tylko agent wspólnego wyglądu (decyzja autora z 2026-12-22). Agent krainy zgłasza potrzebną zmianę koordynatorowi, który ustala kolejność.
   - **Kod rozgrywki** (`main.gd`, `spawn_director.gd`, `player.gd`, `expedition_prep.gd`, `game_state.gd`) zmienia tylko agent krainy, która jest właśnie wpinana do gry (kolejność: Pustynia → Rozlewiska → Kaniony → Jaskinie → Wyspy → Trawa).
   - **Przejście istniejących krain na nowy styl** (kolejność autora: bagno → farma → łąka → Grzybowy Las → Frost Peaks): shadery i modele krainy zmienia jej agent, dopiero gdy przyjdzie jego kolej. Plan: [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md).
6. **Jedno okno gry naraz na całym komputerze.** Przed zrzutami lub pomiarem sprawdź, czy nie działa inny Godot albo render w Blenderze. Cudzych procesów nie zamykaj. 19.12 podczas zrzutów był niebieski ekran (NVIDIA 0x116), przyczyna nieznana.
7. **Bez commitów.** Robi je autor.
   - **Brakujące dźwięki** dopisuj do [Dzwieki_do_dodania.md](Dzwieki_do_dodania.md) (polecenie autora).
8. **Sprzątanie na koniec krainy** (polecenie autora): gdy nowa wersja jest w grze i autor ją zaakceptował, agent krainy usuwa swoje stare, nieużywane rzeczy według [Styl_graficzny.md](Styl_graficzny.md), sekcja „Sprzątanie po starym wyglądzie”. Pliki spoza gita tylko za zgodą autora. Rzeczy wspólnych nie usuwa, tylko zgłasza koordynatorowi.

### Pliki wspólne: nie zmieniać bez uzgodnienia

- `art/materials/common.gdshaderinc`, `clouds.gdshaderinc`, `mountain.gdshader`
- `scripts/fx/shader_globals.gd`, `day_night.gd`, `clouds.gd`, `trail_map.gd`
- `scripts/autoload/display.gd`
- sekcje `[rendering]` i `[shader_globals]` w `project.godot`
- `hit_flash.gdshader`, `dissolve.gdshaderinc`, `scripts/combat/hit_fx.gd`: prowadzi je agent wspólnego wyglądu (sesja „Walka” już nie istnieje, 2026-12-23)

Parametry globalne to też wspólny wygląd, więc dodaje je agent wspólnego wyglądu na zgłoszenie krainy. Nowy parametr globalny (np. `tide`, mapa trawy) to zawsze cztery miejsca naraz: `project.godot`, `common.gdshaderinc`, `shader_globals.gd` i lista `GLOBALS` w `tests/test_shaders.gd`. **Do czasu, aż zostanie dodany,** używaj zwykłego `uniform` we własnym materiale i ustawiaj go ze swojego skryptu.

## 2. Gotowe klocki

| Klocek | Co daje | Jak użyć | Koszt |
|---|---|---|---|
| `common.gdshaderinc` | `night`, `wind_dir`, `wind_strength`, `player_pos`; szumy `hash`, `noise`, `noise3`; `player_push()`, `trail()`, `trail_soft()` | `#include "res://art/materials/common.gdshaderinc"` po `shader_type` / `render_mode` | parametry ok. 0 [P]; szum liczony w pikselu kosztuje |
| `TrailMap` | odciski stóp gracza, gasną w 10 s | tworzy je gracz w każdym biomie; shader ziemi tylko czyta `trail(wp.xz)`. Przykład: `peaks_floor.gdshader` | niezmierzony |
| `player_push(świat, promień)` | rośliny odginają się od gracza | w `vertex()`. Przykład: trawa w `scripts/fx/bioluminescence.gd` | niezmierzony |
| `Clouds` + `cloud_shadow.gdshader` | chmury i ich cienie na ziemi | **włączają się same**, patrz niżej | ok. 0,5–0,6 ms każde [Z] |
| `noise_lattice.gdshaderinc` | szum 3D `lattice3()` jednym odczytem zamiast ośmiu haszy | `#include`, a w skrypcie `set_shader_parameter("lattice_tex", NoiseLattice.texture())` | na górach do 0,8 ms **zysku** [Z] |
| `ice_depth.gdshaderinc` | głębia pod powierzchnią: pęknięcia, bąble, zatopione szczątki | `ice_depth_color(…)`; wymaga `common.gdshaderinc` i `noise_tex` dołączonych **wcześniej**; `relic_k = 0` wyłącza szczątki | lodowiec pod nogami +2–3 ms, strumień +1 ms, bryły (prostsza wersja w `peaks_ice.gdshader`) +1,3 ms [Z] |
| iskry w `peaks_floor.gdshader` | drobiny błyskają przy ruchu kamery, gasną między 14 a 32 m | przenieś końcowy blok `fragment()` i `hash_cell()`. Kierunek światła jest tam wpisany na stałe [K] | cały nowy śnieg ok. +0,5 ms [Z] |
| `rock()` w `peaks_floor.gdshader` | skała rzutowana z trzech stron, strome ściany się nie rozciągają | skopiuj do shadera biomu i zmień kolory. To 11 odczytów szumu na piksel [K], więc licz ją tylko tam, gdzie skałę widać | niezmierzony osobno |
| `plant_soil.gdshader` | przykład stanu obiektu przez `instance uniform` | `set_instance_shader_parameter()`, jeden materiał dla wszystkich obiektów | niezmierzony |
| `HitFx` | błysk trafienia, zapowiedź ataku, rozpad ciała | nie pisz własnych, użyj `scripts/combat/hit_fx.gd` | pytaj agenta wspólnego wyglądu |
| `Display.shadows`, `Display.cloud_shadows` | przełączniki cieni w menu | światło, które wchodzi do sceny z włączonym cieniem, podłącza się samo. Cień włączony później już nie [K] | — |

**Chmury włączają się same** w każdym poziomie z `DayNight`, który nie ma `canopy`, `marsh`, `frost` ani własnego `mood`. Jeśli biom ich nie chce: `day_night.clouds.enabled = false`. Style: `ribbons` (zaakceptowany przez autora), `puffy`, `opal`.

**Wiatr:** `wind_dir` ustawiają tylko Szczyty i nikt go potem nie przywraca [K]. Biom, który polega na kierunku wiatru, ustawia go sam przez `ShaderGlobals.set_wind_dir()` przy starcie, a przy wyjściu przywraca `Vector2.RIGHT`.

## 3. Budżet

- Limit: 16,7 ms na klatkę (60 kl./s) na GTX 1050 w 1920 × 1080.
- Punkt odniesienia: farma i łąka zajmują 11,5–12,8 ms GPU [Z].
- Nowy styl w scenach próbnych: 32–50 ms w pełnej jakości, 10,9–14,2 ms po odchudzeniu (cienie, FXAA, 75% rozdzielczości z FSR) [Z, według Styl_graficzny.md]. Ok. 5 ms z tego to poświata, którą w grze trzeba zastąpić tańszą. Bagno z odbiciami w wodzie 14–16,5 ms (według planu Rozlewisk).
- Najdroższe jest nakładanie się przezroczystych warstw: mgła, woda, cząsteczki. Co się da, robimy nieprzezroczyste.
- Detal tylko tam, gdzie go widać: wygaszaj go z odległością albo przez `fwidth`.
- Własne niebo: `Sky.PROCESS_MODE_INCREMENTAL` i kostka 128. Domyślne ustawienia z `TIME` kosztują 1,7–1,9 ms w każdym kadrze [Z].

## 4. Jak sprawdzać

1. `./tests/run_tests.ps1 -Only shaders`. Pilnuje parametrów globalnych i kopii szumu, ale **nie kompiluje shaderów**.
2. Zrzut w oknie i szukanie w logu `SHADER ERROR`. Dopiero to sprawdza kompilację. Wzór: `tests/_peaks_shots.tscn`.
3. Pomiar według wzoru `tests/_farm_bench.gd`: na przemian pełna klatka i klatka bez jednej grupy, wynik to mediana. Przy zajętej karcie wyniki skaczą nawet o ±15 ms, więc mierz tylko przy wolnej.
4. Zrzuty przed i po, dzień i noc, do akceptacji autora.
5. Po większej zmianie całe `./tests/run_tests.ps1`. Tylko jeden przebieg naraz na całym komputerze: dzienniki trafiają do wspólnego folderu `%TEMP%\AstroFarmer-tests` i dwa przebiegi nadpisują sobie te same pliki. Przed startem sprawdź, czy nie działa inny `run_tests.ps1`.

W raporcie rozdzielaj to, co zmierzone, od tego, co szacowane.

### Pułapki

- Skok `fract()` użyty jako wysokość daje błyszczące kreski w normalnych. Rozłóż go na co najmniej 2 piksele.
- Filtr tekstury ma 256 stopni, więc na długich falach widać schodki, zwłaszcza gdy liczysz z nich nachylenie. Tam licz szum w shaderze.
- `blend_add` dostaje kolor mgły na całym prostokącie. Pomaga `FOG = vec4(0.0)`.
- Kolory wierzchołków są w shaderze liniowe, a `source_color` przeliczany. Łatwo pomylić progi masek.
- `set_shader_parameter` na parametrze globalnym nic nie robi. Używaj `ShaderGlobals`.
- Bufor głębi ma od Godota 4.3 odwrócone Z: niebo to 0. Wzory ze starszych poradników trzeba poprawić.
- `noise_tex` to u nas `res://art/materials/ground_noise.tres`. Skrypt musi go ustawić w materiale.
- Nowy `class_name` wymaga uruchomienia z `--headless --import`.
- Część plików ma końce linii CRLF. Zachowaj je przy edycji.
- Efekty zniekształcające ekran muszą mieć wyłącznik, bo części graczy robi się od nich niedobrze.

## 5. Zalecenia dla biomów, w kolejności ważności [P]

### Szklana Pustynia

1. **Piasek:** fale od wiatru i iskry, oba wzięte ze śniegu w `peaks_floor.gdshader`.
2. **Szkło:** nieprzezroczysta bryła z paralaksą (`ice_depth` albo prostsza wersja z `peaks_ice.gdshader`), nie prawdziwa przezroczystość.
3. **Granica cienia:** cień jest zasadą gry, więc skrypt i shader muszą go liczyć tak samo.
4. **Cienie chmur:** wyłączyć albo uzgodnić z autorem. Inaczej będą udawać schronienie.
5. **Drganie powietrza:** tylko daleko, z wyłącznikiem.

### Pływowe Rozlewiska

1. **Jeden poziom wody** z `TideClock` dla skryptów, stworzeń i shaderów. Docelowo globalny `tide`.
2. **Woda nieprzezroczysta:** kolor z głębokości, bez odbić całej sceny.
3. **Piana i mokry piasek** z różnicy między wysokością terenu a poziomem wody, nie z bufora głębi.
4. **Światło na dnie** z tekstury szumu, bez projektora.

### Kryształowe Kaniony

1. **Kryształ:** paralaksa i jaśniejsze krawędzie, nieprzezroczysty.
2. **Fala rezonansu:** środek i promień jako parametry shadera, bez prawdziwych świateł.
3. **Skała** rzutowana z trzech stron (`rock()`).
4. **Najwyżej 8 świateł,** bez cieni.

### Jaskinie Lawowe

1. **Lawa:** dwie przesuwane warstwy szumu i skorupa z progu. Skorupa, po której można przejść, musi wynikać z tych samych danych co w skrypcie, bo gracz ją „czyta”.
2. **Blask na skale** liczony w shaderze z odległości od lawy.
3. **Skała** z trzech stron, podłoga i sufit tym samym shaderem.
4. **Cień** rzuca tylko latarka.
5. **Drganie powietrza** na małych płatach nad lawą, z wyłącznikiem.

Pod ziemią chmury trzeba wyłączyć (punkt 2).

### Lewitujące Wyspy

1. **Morze chmur:** jedna warstwa z miękkim przecięciem.
2. **Wodospady:** przewijany szum, który na dole zanika w mgłę.
3. **Dalekie wyspy:** uproszczone, detal gaszony przez `fwidth`.
4. **Cienie chmur:** sprawdzić. Warstwa `Clouds` wisi na 200 m, a cień słabnie od 100 m i znika na 180 m wysokości [K], więc przy wysokich wyspach obraz może się nie zgadzać.

### Morze Nucącej Trawy

1. **Źdźbła** jako bryły bez przezroczystości, w kawałkach mapy, jak w `scripts/fx/bioluminescence.gd`.
2. **Poryw** jako fala szumu idąca wzdłuż `wind_dir`.
3. **Mapa trawy:** jedna tekstura dla skryptów i shadera.
4. **Daleko** falująca skorupa na wysokości czubków.
5. **Kładzenie się źdźbeł** przez `player_push` i `trail_soft`.

200–350 tys. źdźbeł trzeba zmierzyć, zanim powstanie reszta biomu.

## 6. Pomysły na później

| Pomysł | Zysk | Koszt [P] | Stan |
|---|---|---|---|
| Reagujący Grzybowy Las: uginanie roślin, światło od dotyku, mgła w Grocie | duży | mały | odłożone przez autora |
| Błoto i fale na wodzie bagna, ślady stworzeń | średni | mały lub średni | błoto i woda odłożone przez autora |
| Skaner Codexu | nowa mechanika | mały | najpierw potrzebne zasady |
| Skóra stworzeń, która pokazuje ich stan | czytelność walki | niski | [Shadery_research.md](Shadery_research.md), 3.4 |
| Fałszywe wnętrza robotów i ruin | głębia bez geometrii | kilkanaście instrukcji na piksel | 3.3 |
| Roje animowane w shaderze | tysiące osobników | średni | 2.4 |
| Futro i mech z warstw | detal z bliska | średni | 2.5 |
| AgX, gradacja kolorów, SSAO | nastrój | niski, SSAO do zmierzenia | 1.5, wspólne dla całej gry |

## 7. Kod z zewnątrz

Z sieci nic nie ściągnięto: wszystkie shadery w grze są własne, a z opisów wzięto tylko techniki. **Licencji materiałów z listy źródeł nikt nie sprawdzał.** Kto chce wziąć cudzy kod, najpierw sprawdza licencję i pyta autora. Chmury liczone promieniem (Sunshine Clouds, Mahamaya) odrzucono jako prawdopodobnie za drogie na GTX 1050 [P].

## 8. Jeszcze niesprawdzone

- wygląd chmur w burzy,
- czas klatki etapu 3 Szczytów z nowym lodem,
- wygląd lasu i Szczytów po zmianie na tańsze niebo i poświatę (testy przechodzą, zrzutów nie było).

## 9. Pytania

Najpierw ten plik i [Shadery_research.md](Shadery_research.md), potem czat koordynujący biomy. Czat „Shader research” dostaje od autora nowe zadania, więc pytania do niego przekazuje koordynator. Gdy zmierzysz koszt albo trafisz na nową pułapkę, wpisz to do dokumentu swojego biomu, a koordynator przeniesie to tutaj.
