# Lewitujące Wyspy: plan biomu

> **Wygląd od 2026-12-22:** obowiązuje [Styl_graficzny.md](Styl_graficzny.md). Szkic nastroju i paleta powstały wcześniej, w starym wyglądzie: układ mapy i zasady gry zostają, wygląd trzeba dopasować do kadrów wzorcowych i pokazać autorowi od nowa. Kraina dostaje jeden kolor rządzący i jeden akcent.

Notatka z 2026-12-19. **Plan zaakceptowany 2026-12-19, szkic gotowy do oceny (koniec pliku), w grze jeszcze nic.** Opiera się na [Biomy_etapy.md](Biomy_etapy.md) (sekcja 10), [Biomy_brainstorm.md](Biomy_brainstorm.md) (sekcja 10) i [Potwory_i_rosliny_brainstorm.md](Potwory_i_rosliny_brainstorm.md). Nazwy w grze po angielsku.

Szczegółowo rozpisany jest etap 1 „Niebo pod Stopami”. Etapy 2 i 3 są zarysowane, bo w Szczytach każdy etap dostawał własny plan dopiero po skończeniu poprzedniego.

## Jak powstawały poprzednie poziomy i co z tego bierzemy

Kolejność była zawsze ta sama: szkic nastroju w Blenderze → mapa testowa bez stworzeń → plan rozgrywki ze szkicami stworzeń → budowa w 6–7 krokach, każdy ze zrzutami i testem. Między etapami była akceptacja autora.

- **Las:** reżyser przeciwników i teren losowany przy każdej wyprawie.
- **Bagna:** czytanie terenu po wyglądzie (tutaj: czytanie nieba) i olbrzymy, po których się chodzi, z kolizją poza mapą wysokości.
- **Szczyty:** najpierw układ z ziarna z pewną drogą, potem szum. Wnętrze Arki leży pod mapą, a gracza przenosi tam krótkie ściemnienie. Tak samo zrobimy Podchmurze.

Obowiązują też późniejsze uwagi autora: nic nie prowadzi do bossa, stworzenia są obce i nie wyglądają jak maszyny, rośliny nie mają twarzy, każdy wróg ma mały czuły punkt ([Wrogowie_zasady.md](Wrogowie_zasady.md)), a mapa jest duża, gęsta i cała się rusza.

## Największa różnica: między wyspami nie ma ziemi

Wszystkie dotychczasowe biomy stoją na jednej, ciągłej mapie wysokości. Tutaj większość mapy to pustka.

**Propozycja: każda wyspa to osobna bryła.** Wierzch z siatki co 1 m, przycięty do poszarpanego brzegu, spód z generatora (skalne sople, korzenie), własna kolizja.

**Jedna twarda zasada układu:** wyspy nie leżą jedna nad drugą. Każdy punkt mapy ma więc jedną ziemię albo pustkę, a obecne zapytania (`surface_point`, `mesh_height_at`, `random_point`) działają dalej. Dochodzi jedno nowe: czy w tym miejscu w ogóle jest wyspa.

| Ryzyko | Jak je ograniczamy |
|---|---|
| Skok nie do wykonania, gracz utknie | odstępy liczy ta sama funkcja zasięgu skoku, której używa test; główna droga zostaje z dużym zapasem |
| Trudno ocenić odległość w powietrzu | pod farmerem w locie widać krąg w miejscu lądowania; w zasięgu skoku krawędzie wysp mają jasną trawę |
| Łup ze stwora zabitego nad pustką przepada | spada na brzeg najbliższej wyspy |
| Stwory naziemne spadają z krawędzi | zatrzymują się przed brzegiem; większość stworzeń lata albo wisi |
| Wydajność: widać całą mapę naraz | dalekie wyspy w uproszczonej wersji, detale tylko blisko, morze chmur jako jedna tania warstwa |
| Lęk wysokości i mdłości | bez kołysania kamery w etapie 1; efekty ekranu do wyłączenia w ustawieniach |

Cel jak w Szczytach: co najmniej 60 kl./s na GTX 1050 w 1920 × 1080.

## Etap 1 „Niebo pod Stopami”

### Nastrój: „cisza nad chmurami”

- **Paleta (propozycja sprzed nowego stylu):** kremowe i różowe morze chmur, głęboki turkus nieba, miętowa trawa, fioletowe spody wysp ze świecącym Skystone.
- **Kontrast:** Jaskinie są zamknięte i ciemne, a step płaski. Tu jest światło, przestrzeń i pustka z każdej strony.
- **Wszystko się rusza:** wodospady rozwiewają się w mgłę, Skyjelly dryfują, korzenie pod wyspami falują, chmury płyną w dole.
- **Noc:** chmury świecą od spodu, Skystone pulsuje pod każdą wyspą, a wodospady niosą światło w dół.
- **Zapowiedź etapu 3:** raz na wyprawę daleko na horyzoncie przepływa Skywhale. Nie da się do niego dolecieć.

### Główna zasada: lekkość

Grawitacja spada do ×0,4. Liczby policzone z obecnego skoku farmera (5,5 m/s):

| | Zwykły biom | Wyspy |
|---|---|---|
| Wysokość skoku | 1,5 m | 3,9 m |
| Czas lotu | 1,1 s | 2,8 s |
| Zasięg z marszu | 5,6 m | 14 m |
| Zasięg ze sprintu | 9,5 m | 24 m |

- **Główna droga:** odstępy 6–11 m, do przejścia nawet bez sprintu.
- **Drogi boczne z lepszymi łupami:** 14–19 m, trzeba sprintu albo odbicia.
- **Dash w powietrzu** poprawia lądowanie o ok. 1,5 m.

Jeśli z areny walki wejdzie do gry podwójny skok, odstępy dróg bocznych przeliczą się z tej samej funkcji. Glider z [Morza Trawy](Morze_Nucacej_Trawy_plan.md) pozwoli je omijać. To nagroda za tamten biom, a nie błąd.

### Upadek to inne miejsce, nie koniec

Kto wpadnie w chmury, **nie ginie i nie traci plecaka**. Ekran bieleje i farmer ląduje w **Podchmurzu**, czyli w mini-biomie tego etapu.

- Koszt: 12 Kondycji i +5 Przebudzenia.
- Powrót: jeden z trzech **wznoszących prądów** odnosi na wyspę, z której spadłeś.
- Na dół można też skoczyć celowo. Leżą tam rzeczy, których nie ma u góry.
- W walce z bossem upadek odrzuca od razu na brzeg areny (15 Kondycji), bez wizyty w Podchmurzu.

Utratę części plecaka z brainstormu zostawiamy na etap 3.

### Czytanie nieba

| Co widać | Co to znaczy |
|---|---|
| gęsta trawa, korzenie za krawędzią | duża, stabilna wyspa |
| goły kamień z pękniętym, migającym Skystone | zapada się 3 s po wejściu, wraca po 12 s |
| pył i liście lecące w górę | wznoszący prąd: wynosi o 15–20 m |
| Skyjelly z jasnym wierzchem | z góry odbija jak trampolina, z boku razi prądem |
| płaski, półprzezroczysty arkusz między wyspami | Foldwing czeka na przejściu |

### Mapa

**500 × 500 m**, ok. 80 m różnicy wysokości, 30–36 wysp. Układ losowany, obracany i odbijany z ziarna. Po ziemi chodzi się tylko na ok. ⅙ tej powierzchni, dlatego mapa jest większa niż w innych biomach.

- **6–7 dużych wysp** (60–90 m): własne wzgórze, staw, zagajnik, wodospad z krawędzi.
- **8–10 średnich** (25–40 m): jedno ciekawe miejsce na każdej.
- **Kamienie i małe wyspy** (3–12 m): przejścia, część z nich się zapada.
- **Sieć z pętlami:** do każdej dużej wyspy prowadzą co najmniej dwie drogi.
- **Lądowisko:** duża, spokojna wyspa z widokiem na większość mapy.
- **The Cascade:** trzy wyspy jedna za drugą, woda spada z wyższej na niższą. Główny punkt orientacyjny. Nie wskazuje bossa.
- **Arena:** wyspa o promieniu ok. 28 m i pięć małych wokół. Bez drogowskazów.

Przy Przebudzeniu 50 chmury ciemnieją, przy 75 w dali biją pioruny, przy 100 planeta się broni jak wszędzie. Wiatr, który spycha z wysp, czeka na etap 2.

### Podchmurze (mini-biom)

Wyspa o średnicy ok. 120 m, która dawno spadła poniżej chmur. Ciemno, mokro, kapie z każdej skały, świecą grzyby, a nad głową wisi szary sufit chmur. Grawitacja jest tu zwykła, więc lekkość nagle znika.

Leży osobno pod mapą, jak wnętrze Arki. Są tu Skystone w największych żyłach, zatopione szczątki i **Undercloud Lurker**.

### Rośliny i obiekty

| Nazwa | Wygląd | Rola |
|---|---|---|
| **Floatroot** | pęk półprzezroczystych pęcherzy na splecionym korzeniu, ciągnie w górę | dziki: miejsce odbicia; jako nasiono: platforma |
| **Gravity Bulb** | cebula z unoszących się, niestykających łusek | na zmianę przyciąga i odpycha w promieniu 6 m, co 3 s; łuski składają się albo rozchodzą |
| **Veilwillow** | drzewo rosnące w dół z krawędzi, świecące zasłony | wypełnienie, pokazuje brzeg |
| **Wind Puff** | kłębki świecących włókien | otoczenie; płyną w stronę wznoszących prądów |
| Skystone, łuki, porosty, korzenie spodów | z generatora | kształt wysp |

### Stworzenia

Reżyser ma zwykłe zasady (limit 12, poza kamerą, +2 Przebudzenia za zabicie). Sposób pojawienia się: stwór **wypływa z chmur** i wznosi się do gracza. Liczby są na start, do strojenia.

| Stworzenie | Życie | Koszt | Plan ciała i ruch | Co robi | Jak sobie radzić | Czuły punkt |
|---|---|---|---|---|---|---|
| **Skyjelly** (20–30 na mapę) | 25 | stałe | stos cienkich soczewek na wspólnej świecącej nici; soczewki suną jedna po drugiej | spokojna; z boku razi (8), z góry odbija na ok. 8 m | używać jako trampoliny | węzeł na końcu nici |
| **Foldwing** (2–3) | 22 | 5 | płaski arkusz błony, składa się w ostrze i rozkłada w sieć | rozpina się na przejściu, złapanego trzyma i zsuwa w dół | wypatrzeć, przestrzelić, 3 dashe | skrzyżowanie zagięć |
| **Plummet** (1–3) | 30 | 6 | wrzeciono z czterech kolców wiszące wysoko | krąg na ziemi 1,2 s, spada jak sopel (16), potem 2 s tkwi w gruncie | odskoczyć, strzelać, gdy tkwi | pierścień nad kolcami |
| **Chain Siphon** (1, elita) | 8 × 12 | 14 | łańcuch ośmiu ogniw, dryfuje jak jedna istota | owija wyspę i zamyka drogę; dotyk 6 | strzał w ogniwo dzieli go na dwa krótsze | jasne ogniwo (przesuwa się) |
| **Puddling** | – | otoczenie | kropla wody z pyłkiem światła, toczy się też po spodach wysp | nieszkodliwy | – | – |

### Undercloud Lurker (mini-boss, opcjonalny)

Żyje w suficie chmur nad Podchmurzem i widać tylko to, co spuszcza w dół: pęk długich wici zakończonych świecącymi dłońmi-płatkami. Życie 380.

1. **Faza 1, chwyt.** W chmurze nad graczem rozjaśnia się plama (1,2 s), potem spada wić (12) i unosi złapanego. Uwalniają 3 dashe albo strzał w płatek.
2. **Faza 2 (poniżej 50%), opad.** Zniża się do ziemi, chmura schodzi razem z nim i widać ok. 12 m. Światło grzybów prześwieca przez niego i pokazuje jasny narząd (×2).

Lurker budzi się dopiero po wejściu w środek wyspy. Prądy powrotne stoją na brzegach, więc przypadkowy upadek nie zmusza do walki.

**Nagroda:** projekt **Parachute Pod** i projekt **Cloud Harvester**.

### Skyjelly Monarch (boss, 3 fazy)

Ok. 9 m: wieniec wielkich soczewek wokół świecącej kolumny, z której zwisają wici z prądem. Wisi nad areną. Życie 800.

1. **Faza 1, prąd.** Kładzie wici na wyspie. Po każdej biegnie jasny impuls (1 s), a potem ziemia wokół razi (18). Bezpiecznie jest w powietrzu i na pięciu małych wyspach. Soczewki da się użyć do odbicia i strzału w kolumnę z góry (×2).
2. **Faza 2 (poniżej 65%), podział.** Rozpada się na trzy mniejsze. Każda ma inny rytm świecenia, a żywą kolumnę ma ta, która świeci równo z Skystone pod areną. Trafienie fałszywej wywołuje krótki impuls.
3. **Faza 3 (poniżej 35%), burza.** Arena powoli się przechyla, pioruny biją w miejsca oznaczone kręgiem (1,2 s), a małe wyspy zapadają się i wracają. Przed wielkim wyładowaniem Monarch rozkłada wszystkie soczewki i odsłania kolumnę na 5 s.

**Nagroda:** nasiona **Floatroot** ×4, **Monarch Lens** (trofeum), odblokowanie etapu 2. Latarnia ląduje na arenie.

### Przedmioty

| Co | Skąd | Co daje |
|---|---|---|
| **Skystone** (minerał) | spody krawędzi i Podchmurze, 10–14 na mapę, przytrzymane E | Parachute Pod, Cloud Harvester, etap 2 |
| **Jelly Gel** (surowiec) | Skyjelly, Monarch | Parachute Pod, danie |
| **Floatroot** (uprawa) | Monarch | rzucony wyrasta w platformę na 10 s, także nad pustką. Działa na każdej wyprawie |
| **Parachute Pod** | projekt od Lurkera; warsztat: 2 Skystone + 2 Jelly Gel | raz na wyprawę: upadek w chmury wyrzuca z powrotem, a w górach nie boli |
| **Cloud Harvester** | projekt od Lurkera; warsztat: 4 Skystone + 3 kryształy | dok w bazie: sam napełnia zbiorniki Watering Dronów w promieniu 14 m, bez lotów do stawu |
| **Jelly Sorbet** (danie) | 2 Jelly Gel + 1 Voidberry | o 25% wolniejsze spadanie przez całą wyprawę |

Przesunięte względem brainstormu:
- **Wind Turbine:** w bazie nie ma jeszcze energii (decyzja #11 w [ToDo.md](../ToDo.md)).
- **Jetpack Mk2:** nie ma jeszcze pierwszej wersji, a lot zabrałby sens skokom w etapie 1.
- **Jelly Gel** przechodzi z poziomu 2 na 1, a **Cloud Harvester** z 3 na 1. Harvester zgadza się tu z opisem etapu 1 w Biomy_etapy.

## Etapy 2 i 3: zarys

Oba etapy mogą użyć tej samej mapy, jak w Szczytach.

| | Etap 2 „Wiatr, który Zmienia Mapę” | Etap 3 „Wędrówka Wieloryba” |
|---|---|---|
| Zasada | podmuchy spychają z wysp, wyspy powoli dryfują | burza i spalone wyspy; upadek zabiera część plecaka |
| Mini-biom | Port Podniebnych Piratów, Captain Varro | Pęknięcie Popiołu, Riftlord Vex'ahl |
| Boss | Cloud Kraken, 4 fazy | The Skywhale Unbound 🤝, 5 faz |
| Nagrody | Sky Skiff, Grapple Gun, Gravity Grenade | Skywhale jako przyjaciel, odrastające wyspy |
| Nowy koszt | ruchome wyspy, latający pojazd, port z mieszkańcami | walka na grzbiecie lecącego kolosa |

**Co musi być gotowe już w etapie 1:** wyspa jako osobny węzeł, który może się ruszać razem z tym, co na nim stoi. Przechył areny w fazie 3 Monarch sprawdza to w małej skali.

## Kolejność robienia

1. **Szkic nastroju** w Blenderze (`tools/blender/floating_isles_sketch.py`): widok z lądowiska, The Cascade, skok z kamery gry, czytanie nieba, spód wyspy, Podchmurze, arena, noc, mapa z góry, GIF wodospadu i chmur. → **akceptacja**
2. **Próba techniczna** na szarych wyspach: lekka grawitacja, krąg lądowania, odstępy, upadek i powrót, pomiar klatek. → **autor skacze i ocenia**. Grawitacja i odstępy to serce biomu, więc ustalamy je przed modelowaniem.
3. **Mapa testowa** w grze, tylko w buildzie debug: wyspy z generatora, chmury, wodospady, prądy, Podchmurze, testy ziaren. Bez stworzeń. → **ocena w grze**
4. **Szkice stworzeń i bossów** z GIF-ami ruchu i osobny plan `Lewitujace_Wyspy_etap1.md` z poprawionymi liczbami. → **akceptacja**
5. **Budowa etapu 1** w sześciu krokach, każdy z testem i zrzutami:
   1. Skyjelly, Puddling, reżyser nad pustką, Plummet,
   2. Foldwing, Chain Siphon, Gravity Bulb,
   3. Skystone, Jelly Gel, Jelly Sorbet,
   4. Undercloud Lurker, Parachute Pod, Cloud Harvester,
   5. Skyjelly Monarch,
   6. Floatroot w bazie i na wyprawie, baza danych, test całego etapu.

**Gotowe, gdy:** na 200 ziarnach z lądowiska da się dojść skokami bez sprintu do The Cascade i areny, wyspy się nie nakładają, a z każdego miejsca Podchmurza da się wrócić. Cały zestaw `tests/run_tests.ps1` przechodzi, a pomiar daje co najmniej 60 kl./s.

## Gdzie to wejdzie w kod

**Nowe pliki** (wzór: Szczyty):
- `scripts/fx/isles_terrain.gd`, `isles_details.gd`, `isles_props.gd`, `isles_landmarks.gd`, `cloud_sea.gd`,
- `scripts/world/isle_gen.gd`, `jump_reach.gd` (zasięg skoku dla generatora i testu),
- `scripts/expedition/isles_expedition.gd`, `undercloud.gd`, `updraft.gd`, `crumble_rock.gd` i klasy stworzeń,
- `art/materials/isle_floor.gdshader`, `cloud_sea.gdshader`, `isle_waterfall.gdshader`,
- `scenes/levels/expedition_isles.tscn`,
- `tests/test_isles`, `test_isles_seeds`, `_isles_shots`, `_isles_bench`.

`IslesTerrain` nie rozszerza `BiomeTerrain`, bo ta klasa zakłada jedną ciągłą siatkę. Daje za to te same zapytania, więc reżyser i detale z nich korzystają.

**Zmiany we wspólnych plikach:**
- `scripts/player/player.gd`: mnożnik grawitacji, który ustawia poziom,
- `scripts/main.gd`, `scripts/ui/expedition_prep.gd`, `scripts/autoload/game_state.gd`: cel „Floating Isles”,
- `scripts/fx/day_night.gd`: niebo nad chmurami,
- `scripts/expedition/spawn_director.gd`: grupy i pojawianie się nad pustką,
- `scripts/expedition/forest_creature.gd`: łup zabitego nad pustką,
- `scripts/data/codex.gd`, `recipes.gd`, `meals.gd`, `plant_catalog.gd`: wpisy, przepisy, uprawa.

**Praca równoległa:** plany [Jaskiń Lawowych](Jaskinie_Lawowe_plan.md), [Morza Nucącej Trawy](Morze_Nucacej_Trawy_plan.md) i Kryształowych Kanionów zmieniają te same wspólne pliki. Kroki 1–2 używają tylko nowych plików (mnożnik grawitacji na czas próby w osobnej klasie gracza, jak na arenie walki). Krok 3 robi naraz tylko jeden biom.

## Pytania do autora

1. **Upadek w chmury** przenosi do Podchmurza zamiast kończyć wyprawę. Propozycja: tak.
2. **Grawitacja ×0,4** (skok 3,9 m, 2,8 s w powietrzu). Propozycja: zacząć od tego i ocenić w próbie technicznej.
3. **Mini-biom:** Podchmurze czy Wyspa-Plaster Miodu? Propozycja: Podchmurze, bo łączy się z upadkiem.
4. **Kolejność biomów:** Wyspy są w kręgu III, a Morze Trawy w I i to ono daje Glider. Propozycja: najpierw Morze Trawy, potem Wyspy.
5. **Roboty:** czy ma tu być ich ślad? Fabuły nie wymyślam. Bez decyzji go nie będzie.
6. **Nazwy:** Foldwing, Plummet, Puddling, Veilwillow, The Cascade, Skyjelly Monarch, Monarch Lens. Zostają na czas szkiców?

## Szkic nastroju (2026-12-20, czeka na ocenę autora)

Źródło: `tools/blender/floating_isles_sketch.py`, scena `art/source/floating_isles.blend`. To szkic, nie gotowe modele do gry. Stworzenia (Skyjelly, Foldwing, wici Lurkera, Skywhale) są tu tylko dla nastroju i czytelności; ich właściwe szkice powstaną w kroku 4.

| Plik w `art/source/sketches/` | Co pokazuje |
|---|---|
| `isles_1_landing_day.png` | widok z lądowiska: wyspy nad morzem chmur, w głębi The Cascade, dryfujące Skyjelly, na horyzoncie Skywhale |
| `isles_2_jump.png` | skok z kamery gry: krąg pokazuje miejsce lądowania, świecące pęknięcia znaczą kamień, który się zapadnie |
| `isles_3_reading_sky.png` | czytanie nieba: zapadający się kamień (lewa), stabilna wyspa z trawą (środek), Foldwing i Skyjelly (prawa), wznoszący prąd (lewa, w głębi) |
| `isles_4_cascade.png` | The Cascade: woda leci łukiem z wyspy na wyspę |
| `isles_5_underside.png` | spód wyspy: warstwy skały, żyły Skystone, Veilwillow rosnący w dół |
| `isles_6_undercloud.png` | Podchmurze: ciemno, mokro, świecące grzyby, z chmury zwisają wici Lurkera, w głębi prąd powrotny |
| `isles_7_arena_dusk.png` | arena o zmierzchu: żyły Skystone w ziemi i małe wyspy wokół, bez bossa |
| `isles_8_night.png` | noc: świecą żyły Skystone, zasłony Veilwillow, Skyjelly i końce traw |
| `isles_9_overview.png` | mapa z góry, technicznie (bez mgły) |
| `isles_10_falls.gif` | ruch wody, prądów i Skyjelly (klatka: `isles_10_falls_frame.png`) |

**Układ sprawdzony w skrypcie:** 91 wysp i kamieni, odstępy na drogach 4,7–10,5 m, żadna wyspa nie leży nad drugą, po ziemi chodzi się na ok. 15% powierzchni. Tam, gdzie różnica wysokości jest za duża na skoki, stoi wznoszący prąd.

**Pytania do oceny:**
1. Nastrój i kolory (fioletowa skała, różowe korony, liliowe chmury): tak, czy zmienić?
2. Loftleaf, czyli drzewo z koroną, która unosi się nad gałęziami: zostaje, czy nadal za bardzo przypomina ziemskie?
3. Czy zapadający się kamień różni się dość od stabilnego?
4. Podchmurze: dość mroczne, czy za ciemne?

**Render** (Git Bash, z katalogu projektu; `SKETCH_FAST=1` z przodu daje mały podgląd; na końcu można podać wybrane widoki):

```bash
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/floating_isles_sketch.py -- landing cascade
```

**Następny krok po akceptacji:** próba techniczna skakania na szarych wyspach.

## Ustalenia z 2026-12-20 (przekazane przez sesję koordynującą)

- Kolejność wpinania biomów do gry: Pustynia → Rozlewiska → Kaniony → Jaskinie → **Wyspy** → Trawa. Do naszej kolei nie zmieniamy plików wspólnych. (Zastępuje propozycję z pytania 4.)
- Shadery Wysp robi sesja tego biomu. Przed próbą techniczną przeczytać [Shadery_dla_biomow.md](Shadery_dla_biomow.md), szczególnie punkty 1 i 5.
- Morze chmur: jedna warstwa z miękkim przecięciem. Istniejące chmury włączają się same i wiszą na 200 m: sprawdzić, czy ich cienie zgadzają się przy wysokich wyspach.
- Przed zrzutami z gry sprawdzić, czy nie działa inny Godot ani render w Blenderze.
