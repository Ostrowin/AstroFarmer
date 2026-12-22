# Kryształowe Kaniony: plan biomu

> **Wygląd od 2026-12-22:** obowiązuje [Styl_graficzny.md](Styl_graficzny.md). Szkic nastroju i paleta powstały wcześniej, w starym wyglądzie: układ mapy i zasady gry zostają, wygląd trzeba dopasować do kadrów wzorcowych i pokazać autorowi od nowa. Kraina dostaje jeden kolor rządzący i jeden akcent.

Notatka z 2026-12-19. **Plan zaakceptowany 2026-12-19, prace wstrzymane 2026-12-22, w grze jeszcze nic nie ma.** Opiera się na [Biomy_etapy.md](Biomy_etapy.md) (sekcja 9), [Biomy_brainstorm.md](Biomy_brainstorm.md) (sekcja 9) i [Potwory_i_rosliny_brainstorm.md](Potwory_i_rosliny_brainstorm.md). Nazwy w grze po angielsku.

Szczegółowo rozpisany jest etap 1 „Rezonans”. Etapy 2 i 3 są zarysowane; własne plany dostaną po skończeniu poprzedniego, jak w Szczytach.

## Stan na 2026-12-22: prace wstrzymane

- **Pauza** do pierwszego kawałka gry w nowym stylu; wznowienie na sygnał autora (przekazała sesja koordynująca biomy). Do tego czasu bez prób technicznych, renderów i zmian w kodzie. Uwagi autora do mapy i pomysłów zapisujemy tutaj.
- **Gotowe:** plan (zaakceptowany 2026-12-19) i szkic nastroju: 9 kadrów i GIF, opisane w [Krysztalowe_Kaniony_szkic.md](Krysztalowe_Kaniony_szkic.md).
- **Czeka na autora:** ocena układu mapy i pomysłów ze szkicu (nie wyglądu) i decyzja, czy w Great Chord ma być ślad robotów (na razie same kryształy).
- **Po wznowieniu:** dopasować wygląd do [Styl_graficzny.md](Styl_graficzny.md) i pokazać autorowi, potem próba zasady na szarych bryłach (krok 2 z „Kolejności robienia”). Wcześniej przeczytać [Shadery_dla_biomow.md](Shadery_dla_biomow.md).
- **Kolejność wpinania do gry** (przekazana przez sesję koordynującą biomy): Pustynia → Rozlewiska → **Kaniony** → Jaskinie → Wyspy → Trawa. Do swojej kolejki nie zmieniamy plików wspólnych.

Render szkicu od nowa (z katalogu projektu; na końcu można podać same wybrane widoki, np. `-- mesa chain`):

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b -noaudio -P tools/blender/crystal_canyons_sketch.py
```

## Co bierzemy z poprzednich poziomów

Las, Bagna i Szczyty powstały w tej samej kolejności: szkic nastroju → akceptacja → mapa testowa bez stworzeń → plan rozgrywki ze szkicami stworzeń → akceptacja → budowa w 6–7 krokach z testami i zrzutami. Tu robimy tak samo.

| Skąd | Co przejmujemy |
|---|---|
| Las | kanion w mapie wysokości: oś, rampy, miejsca na ścianie (`canyon_wall_mount` w `forest_terrain.gd`) |
| Bagna | chodzenie po bryłach nad terenem, jak po gałęziach olbrzymów (tu: łuki skalne) |
| Szczyty, etap 1 | szlak wycięty przed szumem (przejście jest na każdej mapie), obrażenia od upadku, żyły rudy (`FrostVein`) |
| Szczyty, etap 2 | hałas, który coś uruchamia (`noise()` przy lawinach), pierścienie rezonansu u Prism Wardena |
| Szczyty, etap 3 | wnętrze pod mapą z wejściem przez ściemnienie (Arka), wąż z segmentów (`WyrmRig`), głębia w lodzie (`ice_depth.gdshaderinc`) |

Stałe zasady autora: nic nie prowadzi do bossa, stworzenia są obce i nie wyglądają jak maszyny, rośliny nie mają twarzy, każdy wróg ma mały czuły punkt ([Wrogowie_zasady.md](Wrogowie_zasady.md)), mapa ma co najmniej 300–400 m boku i jest gęsta od szczegółów.

### Czego nie powtarzać

- **Prism Warden** (Szczyty II) już odbija kule i jest wrażliwy, kiedy dźwięczy. W Kanionach rezonans jest więc narzędziem gracza w terenie, a nie tarczą wroga.
- **Hjaltar** (Szczyty III) już wyskakuje spod podłogi. Shardcoil porusza się po ścianach i rozpada się na części.
- **Dolina Kryształowych Golemów** jest różowo-złota i ciepła. Kaniony są chłodne, ostre i naelektryzowane.

## Etap 1 „Rezonans”

### Nastrój: „cisza przed burzą”

- **Paleta (propozycja sprzed nowego stylu):** ciemna, granatowo-śliwkowa skała, w niej turkusowe i fioletowe kryształy, rudy złocą się ciepłym rdzeniem. Niebo wysoko, wąskie, w kolorze zielonkawego zmierzchu.
- **Dwa światy na jednej mapie:** na krawędzi jest jasno, wietrznie i widać daleko. Na dnie jest cień, a światło dają ściany.
- **Noc** jest tu najładniejsza: ściany świecą od środka, a każdy dźwięczący kryształ rozlewa krąg światła.
- **Wszystko się rusza:** drobiny unoszą się wzdłuż ścian, w kryształach płyną iskry, odłamki wiszą i powoli się obracają, między ostrzami przeskakują małe wyładowania.

### Główna zasada: strzał w kryształ

Trafiony **Chime** (kryształ dźwięczny) rozbłyska, a po 0,8 s wypuszcza falę. Fala uruchamia sąsiednie Chime'y w zasięgu 8 m, więc jeden strzał może pójść łańcuchem przez pół kanionu. Trafia wszystkich: stwory i gracza.

| Co widać | Nazwa | Co robi | Liczby na start |
|---|---|---|---|
| mleczny, tępy blok | **Dullstone** | nic, dobra osłona przed falą | – |
| wysoki turkusowy graniastosłup, w środku biega iskra | **Chime** | fala po ziemi, łańcuch do sąsiadów | 12 obrażeń, promień 6 m, odnowienie 12 s |
| skręcona bryła ze złotym rdzeniem | **Energy vein** | E przez 2 s: 3 Energy Crystal; od strzału albo fali pęka i zostaje 1 | 8–12 żył na mapę |
| rząd fioletowych odłamków wiszących nad przepaścią | **Shardwalk** | dźwięk układa odłamki w kładkę | trzyma 10 s, od 7. s migocze |

- Falę można przeskoczyć albo przeczekać za skałą lub Dullstone'em.
- Rodzaje różnią się **kształtem i ruchem**, nie tylko kolorem. Zasada jest czytelna bez dźwięku, bo dźwięki autor doda później.
- Shardwalki to skróty i miejsca z lepszymi znajdźkami. Do każdego ważnego miejsca prowadzi też zwykła droga.

**Dlaczego to niesie cały etap:** ten sam strzał jest bronią, drogą i ryzykiem utraty rudy. Gracz przed strzałem patrzy, co stoi obok.

### Mapa

400 × 400 m, dno 35–45 m poniżej krawędzi. Układ z ziarna, obracany i odbijany.

- **Lądowisko** na płaskowyżu, z widokiem na kaniony.
- **Trzy kaniony** schodzą się w centralnym rozlewisku. Dno ma 16–40 m szerokości, a przewężenia co najmniej 10 m, żeby kamera się mieściła.
- **5–6 zejść** szerokimi rampami o nachyleniu najwyżej 0,6, w tym jedno blisko lądowiska. Z każdego miejsca na dnie da się wyjść bez Shardwalku.
- **Skalne łuki** nad kanionami: 3–4, można po nich przejść.
- **Great Chord:** ściana z kilkudziesięciu kryształowych słupów wysokich na ok. 50 m, jak zastygła fala. Punkt orientacyjny w centrum. Na szczycie, do którego wchodzi się ścieżką i dwoma Shardwalkami (albo dłuższą półką), leży projekt Tuning Fork.
- **Mesa Ula:** samotna góra co najmniej 120 m od lądowiska.
- **Amfiteatr Shardcoila:** ślepa odnoga kanionu o promieniu ok. 28 m, bez drogowskazów.

Upadek boli jak w Szczytach (od 7 m). Przebudzenie działa jak wszędzie. Od 50 zbiera się sucha burza i Chime'y same czasem dzwonią (zapowiedź 2 s), a prawdziwe pioruny czekają na etap 2.

### Rośliny i obiekty

| Nazwa | Wygląd | Rola |
|---|---|---|
| **Shardburst** | krzak cienkich ostrzy wokół napiętego pąka | przy zbliżeniu drży (1 s) i wyrzuca odłamki (8); fala odpala go z daleka |
| **Staticgrass** | włosowate, szklane źdźbła | stają dęba przy wyładowaniu i pokazują, dokąd dojdzie fala |
| **Bloodsap Tree** | obcy parasol z żyłkowanych płyt, czerwona żywica | na krawędzi; żywica: 20 Kondycji, raz na drzewo |
| **Prismvine** | pnącza z pryzmatów, rzucają tęczowe plamki | wypełnienie ścian |
| ostrogi, geody, wiszące odłamki, piarg | z generatora | zasłony, skala i gęstość |

### Stworzenia

Reżyser jak dotąd (limit 12, poza kamerą, +2 Przebudzenia za zabicie). Pojawienie się: **geoda w ścianie albo podłodze pęka** i po 1,5 s wychodzi stwór. Liczby do strojenia.

| Stworzenie | Życie | Koszt | Plan ciała i ruch | Co robi | Jak sobie radzić | Czuły punkt |
|---|---|---|---|---|---|---|
| **Voltmite** (4–6) | 8 | 2 | dwie połówki geody spięte błoną, kłapie i odbija się od ziemi | zjada żyły (jedna sztuka co 8 s); ugryzienie 4 i kradzież 1 Energy Crystal z plecaka; zabity oddaje | łańcuch fal, ale ostrożnie z żyłą | iskra w błonie |
| **Refractor** (1–2) | 35 | 7 | trzy szklane płaty krążą wokół jasnej nitki, wisi przy ścianie | składa płaty w soczewkę (1 s, cienka linia celu), potem promień (14) | zejść z linii za skałę; fala rozrzuca płaty na 3 s | nitka między płatami |
| **Arcspinner** (1) | 50 | 9 | wrzeciono zawieszone w poprzek kanionu, przesuwa się, zwijając własną nić | rozpina naelektryzowane nici między kryształami: 10 i spowolnienie na 2 s | fala w kryształ na końcu zrywa nić i nim zakręca | węzeł, z którego wychodzi nić |
| **Stormhusk** (1, elita) | 80 | 14 | ciężki stożek na wieńcu iglic, idzie, skręcając się jak wiertło | ładuje się z dźwięczących kryształów; naładowany wali w ziemię falą 9 m (20) | nie strzelać w Chime'y obok niego; tuż po wyładowaniu ×1,5 | szczelina ze światłem u góry |
| **Chimedrift** | – | otoczenie | ławica wiszących dzwoneczków-płatków | nieszkodliwa, ławica rozpryskuje się na falę | – | – |

Stormhusk odwraca główną zasadę: przy nim rezonans szkodzi graczowi. Dlatego wchodzi do puli dopiero po 3 minutach wyprawy.

### Mesa Ula i The Hive Voice (mini-boss, opcjonalny)

Góra wydrążona przez rój: tunele z bursztynowej żywicy, ciepło, wilgoć, miękkie ściany. Żaden Chime tu nie rośnie, więc **gracz traci swoją zasadę**. Wnętrze leży osobno pod mapą, jak Arka.

Rój to nie pszczoły: **Hummers** są jednoskrzydłymi nasionkami, które wirują i latają w kluczach (6 życia, żądło 4). The Hive Voice to wisząca kolumna miękkich fałd żywicy z wieńcem drgających błon. Życie 400.

1. **Faza 1, chór.** Stoi w miejscu i kieruje trzema kluczami. Przed rozkazem błony rozbłyskują po stronie, z której nadlecą (1 s).
2. **Faza 2 (poniżej 50%), solo.** Odrywa się i pełznie po ścianach. Zalepia wyjścia żywicą i woła Hummersy, które się z nią zlewają w tarczę. Zestrzelone klucze odsłaniają środkową błonę (×2).

Po śmierci rój milknie i siada, już niegroźny. W bazie danych zostaje zdanie o jednym umyśle roju.

**Nagroda:** **Humcomb** (ul do bazy) i Hive Resin ×4.

### Shardcoil (boss, 3 fazy)

Młody Kryształowy Lewiatan, ok. 16 m: dwanaście osobnych odłamków, które trzyma razem tylko dźwięk. Płynie, a odłamki falują jeden za drugim. Głowa to pęknięta geoda z jasną szczeliną. Życie 850. W amfiteatrze stoi osiem Chime'ów i cztery bloki Dullstone.

1. **Faza 1, ze ścian.** Przenika przez ścianę i przelatuje przez arenę do przeciwległej. Wcześniej ściana jaśnieje w miejscu wyjścia (1,2 s). Trafienie 20.
2. **Faza 2 (poniżej 65%), rezonans.** Owija się wokół Chime'a i dzwoni falami przez arenę. Jeśli gracz odpali sąsiedni kryształ **w tej samej chwili** (±0,5 s, oba błyskają), dźwięki się znoszą: odłamki opadają na 5 s i świeci rdzeń (×2). Zwykła fala bez wyczucia też go rani.
3. **Faza 3 (poniżej 30%), pod podłogą.** Pędzi pod szkłem podłogi i widać jego światło. Wyskakuje przy ostatnim krysztale, który dźwięczał, więc gracz **wybiera miejsce zasadzki**. Kiedy wszystkie Chime'y milczą, wyskakuje pod graczem.

**Nagroda:** nasiona **Crystal Bloom Mk2** ×3, **Shardcoil Vertebra** (trofeum), odblokowanie etapu 2. Latarnia ląduje w amfiteatrze.

### Przedmioty

| Co | Skąd | Co daje |
|---|---|---|
| **Energy Crystal** (surowiec) | żyły, Voltmite'y | Tuning Fork, później broń energetyczna i drony |
| **Tuning Fork** | projekt na Great Chord; warsztat: 5 Energy Crystal + 2 Bog Iron | własne fale ranią o połowę słabiej, Shardwalk trzyma 15 s |
| **Hive Resin** (surowiec) | Mesa Ula | Humcomb, danie |
| **Humcomb** | projekt od The Hive Voice; warsztat: 4 Hive Resin + 2 Energy Crystal | budowla w bazie: co cykl 1 miód, a uprawy w promieniu 6 m dają +1 plonu |
| **Static Honey Cake** | kuchnia: 2 miody z Humcomb | dash odnawia się o 25% szybciej przez całą wyprawę |
| **Crystal Bloom Mk2** (uprawa) | Shardcoil | obrońca w najeździe: razi prądem do 3 szkodników, zasięg 5 m |

Co czeka i dlaczego:
- **Battery Bank, Power Grid:** w bazie nie ma jeszcze energii (decyzja #11 w [ToDo.md](../ToDo.md)).
- **Laser Pistol:** bronie są na arenie testowej i czekają na wybór ([Walka_plan.md](Walka_plan.md)).
- **Piorunochron dla bazy** z Crystal Bloom Mk2: kiedy w bazie będą burze.

## Etapy 2 i 3: zarys

| | Etap 2 „Burza Elektryczna” | Etap 3 „Pola EMP” |
|---|---|---|
| Mapa | ta sama co w etapie 1, dochodzą platformy na krawędziach | ta sama, dochodzą przepaście i pękająca podłoga |
| Zasada | pioruny biją w najwyższe kryształy; ustawiasz, w co uderzą | pulsujące pola wyłączają latarkę, drony i Cryo Rifle |
| Mini-biom | Manakuźnie Kultu, Forge-Priest Zeryth | Wodospad Ciszy, Moss Titan |
| Boss | Prism Seraph, 4 fazy | Vorrhak, the Singing Spine, 5 faz |
| Nowy koszt | ludzie-kultyści, wiązki energii | duży wąż śpiewający, pękająca arena |

**Do wyjaśnienia przed etapem 3:** finał Vorrhaka zagłusza Resonance Harp, a w grze jest ona już budowlą w bazie (obrońca ze Szczytów II). Najprościej: pokonanie Vorrhaka ułatwi przenośna harfa z Tuning Forka i Songglass Shard.

Dobra wiadomość dla zakresu: etapy 2 i 3 dokładają zawartość do tej samej mapy, jak w Szczytach.

## Ryzyka

| Ryzyko | Jak je ograniczamy |
|---|---|
| Siatka co 2 m rozciąga strome ściany | skała w shaderze rzutowana z trzech stron, na ścianach kryształowe płyty i ostrogi z generatora |
| Łańcuch fal zabija gracza bez jego winy | jedna seria trafia gracza najwyżej raz na 1 s, Staticgrass pokazuje zasięg, przy lądowisku nie ma Chime'ów |
| Reżyser postawi stwora na krawędzi, 40 m nad graczem | nowy filtr: różnica wysokości najwyżej 8 m |
| Setki świecących kryształów | świecenie w shaderze, najwyżej 8 prawdziwych świateł naraz, wędrujących do najbliższych fal |
| Przezroczyste kryształy są drogie | kryształy nieprzezroczyste z udawaną głębią, jak lód w Szczytach |
| Podwójny skok z areny walki zmieni dostępność półek | odległości Shardwalków i półek sprawdzić dla obu skoków |

Cel wydajności: co najmniej 60 kl./s na GTX 1050 w 1920 × 1080, jak dotąd.

## Kolejność robienia

1. **Szkic nastroju** w Blenderze (`tools/blender/crystal_canyons_sketch.py`): widok z krawędzi, dno w dzień i w nocy, cztery rodzaje kryształów obok siebie, Great Chord, Mesa Ula, amfiteatr, mapa z góry, GIF łańcucha fal. → **akceptacja**
2. **Próba zasady** w osobnej scenie na szarych bryłach: Chime'y, łańcuch, Shardwalk, żyła i kilka celów. Pytanie jest jedno: czy strzelanie w kryształy bawi? Jeśli nie, zmieniamy zasadę, zanim powstanie mapa.
3. **Mapa testowa** w grze, tylko w buildzie debug: teren, kryształy, rośliny, miejsca, testy ziaren. Bez stworzeń. → **ocena w grze**
4. **Szkice stworzeń i bossów** z GIF-ami ruchu i plan `Krysztalowe_Kaniony_etap1.md` z poprawionymi liczbami. → **akceptacja**
5. **Budowa etapu 1** w sześciu krokach, każdy z testem i zrzutami:
   1. żyły i Energy Crystal, reżyser z filtrem wysokości, Voltmite,
   2. Refractor, Arcspinner, Shardburst,
   3. Stormhusk, Chimedrift, projekt na Great Chord i Tuning Fork,
   4. Mesa Ula, Hummers, The Hive Voice,
   5. Humcomb i Static Honey Cake w bazie,
   6. Shardcoil, Crystal Bloom Mk2, baza danych, test całego etapu.

**Gotowe, gdy:** na 200 ziarnach da się dojść z lądowiska do Great Chord, Mesy i amfiteatru oraz wrócić bez Shardwalków, cały zestaw `tests/run_tests.ps1` przechodzi, a pomiar daje co najmniej 60 kl./s.

## Gdzie to wejdzie w kod

**Nowe pliki** (wzór: Szczyty):
- `scripts/fx/canyons_terrain.gd`, `canyons_details.gd`, `canyons_props.gd`, `canyons_landmarks.gd`, `canyons_mood.gd`,
- `scripts/world/shard_gen.gd`,
- `scripts/expedition/canyons_expedition.gd`, `resonance.gd` (fale i łańcuchy jako czysta logika, testowana bez sceny, jak `Warmth`), `chime_crystal.gd`, `shardwalk.gd` i klasy stworzeń,
- `art/materials/canyons_floor.gdshader`, `canyons_crystal.gdshader`, `resonance_ring.gdshader`,
- `scenes/levels/expedition_canyons.tscn`,
- `tests/test_canyons`, `test_canyons_seeds`, `_canyons_shots`, `_canyons_bench`.

**Zmiany we wspólnych plikach:** `main.gd`, `expedition_prep.gd`, `game_state.gd`, `day_night.gd`, `spawn_director.gd`, `codex.gd`, `recipes.gd`, `meals.gd`, `plant_catalog.gd`, `raid.gd`.

Te same pliki zmienią też [Jaskinie Lawowe](Jaskinie_Lawowe_plan.md), a w folderze pracują inne sesje. Dlatego kroki 1–2 używają tylko nowych plików, a od kroku 3 biomy powinny iść **jeden po drugim**. Kaniony nie potrzebują sufitu nad mapą, więc technicznie są prostsze od Jaskiń.

## Pytania do autora

1. **Zasada etapu 1:** strzał w kryształ jako broń, droga i ryzyko naraz. Propozycja: tak.
2. **Mini-biom:** Mesa Ula czy Działka Starego Poszukiwacza? Propozycja: Mesa Ula, bo miękkie, ciepłe gniazdo mocniej kontrastuje z kryształem.
3. **Kolejność:** Kaniony przed Jaskiniami Lawowymi czy po nich? Propozycja: Kaniony najpierw.
4. **Robot:** czy w Great Chord ma być wrośnięty ślad robotów? Fabuły nie wymyślam. Bez decyzji zostają same kryształy.
5. **Nazwy:** Chime, Shardwalk, Voltmite, Refractor, Arcspinner, Stormhusk, Hummers, Humcomb, Shardcoil. Zostają na czas szkiców?
