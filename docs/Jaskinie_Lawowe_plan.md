# Jaskinie Lawowe: plan biomu

> **Wygląd od 2026-12-22:** obowiązuje [Styl_graficzny.md](Styl_graficzny.md). Szkic nastroju i paleta powstały wcześniej, w starym wyglądzie: układ mapy i zasady gry zostają, wygląd trzeba dopasować do kadrów wzorcowych i pokazać autorowi od nowa. Kraina dostaje jeden kolor rządzący i jeden akcent.

Notatka z 2026-12-19. **Plan zaakceptowany 2026-12-19 („Akceptuję, rób szkic”). Szkic nastroju czeka na ocenę ([Jaskinie_Lawowe_szkic.md](Jaskinie_Lawowe_szkic.md)), w grze nic jeszcze nie ma.** Opiera się na [Biomy_etapy.md](Biomy_etapy.md) (sekcja 6), [Biomy_brainstorm.md](Biomy_brainstorm.md) (sekcja 6) i [Potwory_i_rosliny_brainstorm.md](Potwory_i_rosliny_brainstorm.md). Nazwy w grze po angielsku.

Szczegółowo rozpisany jest etap 1 „Gardło Wulkanu”. Etapy 2 i 3 są tylko zarysowane, bo w Szczytach każdy etap dostawał własny plan dopiero po skończeniu poprzedniego.

## Jak powstawały poprzednie poziomy

| Krok | Las | Bagna | Szczyty |
|---|---|---|---|
| 1. Szkic nastroju w Blenderze, akceptacja | `Grzybowy_Las_szkic.md` | `Bagna_Mgiel_szkic.md` | `Mrozne_Szczyty_szkic.md` |
| 2. Mapa testowa w grze, bez stworzeń i bossa | tak | tak | tak |
| 3. Plan rozgrywki ze szkicami stworzeń, akceptacja | `Grzybowy_Las_etap1.md` | `Bagna_Mgiel_etap1.md` | `Mrozne_Szczyty_etap1..3.md` |
| 4. Budowa w krokach, zrzuty i test | etap 1 | etap 1 (7 kroków) | etapy 1–3 (po 6 kroków) |

Co przejmujemy:
- **Jedna zasada na etap.** Las ma grzybnię, Bagna czytanie wody, Szczyty czytanie gór i wychłodzenie.
- **Teren z ziarna:** najpierw układ miejsc i przejść, dopiero potem szum. Przejście istnieje wtedy na każdej mapie.
- **Wspólny kod:** `BiomeTerrain`, `SpawnDirector`, `Seeds`, `DetailGen`, baza `expedition.gd`.
- **Komplet plików biomu:** teren, detale, propsy, miejsca, nastrój, wyprawa i scena.
- **Testy:** `test_<biom>` i `test_<biom>_seeds`, do tego zrzuty `_<biom>_shots` i pomiar `_<biom>_bench`.

Co zmieniły późniejsze uwagi autora:
- Nic nie prowadzi do bossa.
- Stworzenia są obce, a nie ziemskie, i nie wyglądają jak maszyny. Rośliny nie mają twarzy.
- Każdy wróg ma mały czuły punkt ([Wrogowie_zasady.md](Wrogowie_zasady.md)).
- Mapy mają co najmniej 300–400 m boku i dużo szczegółów.

## Największa różnica: sufit

Dotychczasowe biomy to mapa wysokości pod gołym niebem. Jaskinie w Lesie są osobnymi kopcami, tunele w Szczytach są wycięte w lodowcu, a wnętrze Arki leży pod mapą. Tutaj pod ziemią jest **cały poziom**.

**Propozycja: dwie mapy wysokości.** Podłoga powstaje jak dotąd w `BiomeTerrain`, a sufit to druga siatka z tego samego układu. Ściana jest tam, gdzie podłoga i sufit się spotykają.

- **Zalety:** działają obecne zapytania o wysokość, rozsiew detali, reżyser i testy z ziarna.
- **Ograniczenie:** jedno miejsce mapy ma jedną podłogę. Mosty i półki nad lawą będą osobnymi bryłami z kolizją, jak gałęzie olbrzymów na Bagnach.
- **Odrzucone: voxele** (dowolny kształt). Wymagałyby nowego generatora, kolizji i zapytań, a etap 1 tego nie potrzebuje.

| Ryzyko | Jak je ograniczamy |
|---|---|
| Kamera za plecami obija się o ściany i strop | korytarze od 10 m szerokości i 7 m wysokości, sprawdzone w szarej bryle przed modelowaniem |
| Siatka co 2 m daje kanciaste ściany | skała w shaderze rzutowana z trzech stron, a przy ścianach bryły i nacieki z generatora |
| Reżyser wypuści stwora za ścianą, w sąsiedniej komorze | nowy filtr: do miejsca pojawienia musi prowadzić krótka droga, a nie tylko odległość 25–45 m |
| Dużo świateł zabije wydajność | blask lawy na skale liczy shader z odległości od lawy; prawdziwych świateł jest kilka, a cień rzuca latarka |
| Za ciemno, nic nie widać | lawa, grzyby i kryształy zawsze pokazują kształt komory, a latarka daje szczegóły |

Cel wydajności jak w Szczytach: co najmniej 60 kl./s na GTX 1050 w 1920 × 1080.

## Etap 1 „Gardło Wulkanu”

### Nastrój: „żar w ciemności”

- **Paleta (propozycja sprzed nowego stylu):** prawie czarny bazalt z fioletowym odcieniem, pomarańczowa lawa i turkusowe akcenty roślin. Na Jezioro Zimnego Kryształu czeka czysty błękit.
- **Kontrast:** Szczyty są jasne, otwarte i idą w górę. Jaskinie są ciemne, zamknięte i idą w dół.
- **Wszystko się rusza:** płyty skorupy dryfują po lawie, iskry lecą w górę, popiół opada, powietrze drży nad żarem, z sufitu kapie.
- **Pora dnia** jest widoczna tylko w szybie nad lądowiskiem i w kilku pęknięciach stropu. W głębi jest zawsze ciemno.

### Główna zasada: światło

Latarka (F) już jest w grze, ale dotąd tylko świeciła. Tutaj **jedne stworzenia uciekają od światła, a inne do niego lgną**. Gracz decyduje, kiedy ją zgasić.

- Włączona: widać drogę i pęknięcia w skorupie, rój Skitterlings się cofa.
- Zgaszona: Ashveil i Pale Lurker gubią gracza, a rój podchodzi.
- Każdy stwór świeci po swojemu, więc walka po ciemku jest czytelna.

Nie dokładam paska gorąca. Byłby odwróconym paskiem Warmth ze Szczytów, a gracz dostałby dwie nowe zasady naraz (pytanie 2).

### Czytanie lawy

| Co widać | Co to znaczy | Liczby na start |
|---|---|---|
| czarna, matowa skała | pewny krok | pełna prędkość |
| ciemna skorupa z cienkimi żyłkami żaru | trzyma chwilę | pęka po 2,5 s stania, wraca po 15 s |
| jasna, płynąca lawa | parzy | 20 Kondycji i wyrzut na najbliższy brzeg, potem 1,5 s ochrony |
| świecący ślad na skale | przeszedł Slagcrawler | 5 Kondycji/s, stygnie po 8 s |
| błękit i szron | zimno, bezpiecznie od żaru | po kąpieli 20 s: ślady nie parzą, skorupa trzyma 2× dłużej |

### Mapa

400 × 400 m, ok. 60 m różnicy wysokości. Układ jest losowany, obracany i odbijany z ziarna.

- **Lądowisko:** dno szybu wulkanicznego otwartego na niebo. Wpada tu słup dziennego światła.
- **8–10 komór** o szerokości 40–80 m, połączonych korytarzami. Układ zawiera pętle, żeby nie wracać ciągle tą samą drogą.
- **Rzeka lawy** przecina mapę. Przechodzi się po skalnych mostach albo, szybciej i ryzykowniej, po skorupie.
- **Wielki Lawospad** w centralnej komorze: punkt orientacyjny widoczny z kilku wylotów. Nie wskazuje bossa.
- **Cinder Island:** wyspa na jeziorze lawy, która jest żywym kolosem. Budzi się, gdy na niej stoisz, i powoli płynie na drugi brzeg. Na grzbiecie leży projekt Heat Shield.
- **Jezioro Zimnego Kryształu:** mini-biom na uboczu, co najmniej 100 m od lądowiska.
- **Komora Vurry:** arena, promień ok. 26 m, bez drogowskazów.

Przebudzenie działa jak wszędzie, ale zamiast burzy są **wstrząsy**: od 50 sypie się pył, od 75 spadają kamienie (wcześniej widać cień), a przy 100 planeta się broni jak dotąd.

### Rośliny i obiekty

| Nazwa | Wygląd | Rola |
|---|---|---|
| **Lantern Fungus** | pęki półprzezroczystych kloszy na cienkich nóżkach, turkusowe światło | światło w korytarzach, potem uprawa w bazie |
| **Flare Lily** | zwinięte, żarzące się łuski na łodydze jak wystygły drut | wystrzeliwuje płonące nasiona w światło latarki; po zgaszeniu milknie |
| **Emberroot** | korzenie zwisające ze stropu, w środku płynie żar | wypełnienie, żar pulsuje |
| **Coldglass** | błękitne kryształy, szron wokół | przy jeziorze; odłamki do zbierania |
| nacieki, bazaltowe kolumny, pęcherze skały | z generatora | zasłony i kształt komór |

### Stworzenia

Reżyser bez zmian zasad (limit 12, poza kamerą, +2 Przebudzenia za zabicie). Sposób pojawienia się: **skała pęka żarem** albo stwór wychodzi z lawy. Liczby są na start, do strojenia.

| Stworzenie | Życie | Koszt | Plan ciała i ruch | Co robi | Światło | Czuły punkt |
|---|---|---|---|---|---|---|
| **Slagcrawler** (1–3) | 45 | 6 | wór żaru obłożony płytkami żużlu; przelewa się sam przez siebie | pełznie na gracza, zostawia parzący ślad, z bliska chlapie (10) | obojętny | szczelina żaru z przodu |
| **Skitterlings** (rój 6–8) | 6 | 1,5 | trójnożne okruchy z jednym świecącym stawem, skaczą jak iskry | obiegają gracza i kąsają z ciemności (3) | **ucieka** ze stożka latarki | świecący staw |
| **Ashveil** (1–2) | 30 | 7 | wirujące płaty popiołu wokół żarzącej się nitki | owija gracza, przygasza latarkę i dusi (4/s); dash zrywa | **lgnie** do latarki, po zgaszeniu gubi gracza | węzeł na nitce |
| **Arcwhip** (1) | 70 | 14 | długa wstęga z ogniw; wyskakuje łukiem z lawy i w nią wpada | na brzegu lawy rośnie jasny krąg (1 s), potem łuk nad przejściem (20) | obojętny | jasne ogniwo w środku łuku |
| **Emberfly** | – | otoczenie | unoszący się pierścień z kropelką żaru | nieszkodliwy, krąży przy grzybach | lgnie do latarki | – |

### Pale Lurker (mini-boss, opcjonalny, Jezioro Zimnego Kryształu)

Długi, przeświecający stwór z głębi, bez oczu. Wzdłuż ciała ma wachlarze czułych włókien, w środku świeci blady narząd. Życie 380.

1. **Faza 1, nasłuch.** Krąży pod taflą i atakuje ostatnie miejsce, gdzie było światło albo hałas. Strzał zdradza pozycję na 2 s. Zgaszona latarka i chód pozwalają go obejść.
2. **Faza 2 (poniżej 50%), szron.** Wynurza się i zamraża brzeg. Wabi się go światłem na kolumny Coldglass: uderzenie ogłusza go na 3 s i odsłania narząd (×2).

**Nagroda:** nasiona Lantern Fungus ×3, projekt **Coldglass Flask**. Ślepe ryby pływają w jeziorze jako otoczenie, a do akwaponiki wrócimy, gdy będzie w bazie.

### Molten Matriarch Vurra (boss, 3 fazy)

Matka Slagcrawlerów, ok. 6 m: fałdy żaru pod płytami żużlu, od góry korona pękniętych skorup, od spodu prześwituje jasny rdzeń. Życie 800.

1. **Faza 1, ślad.** Pełznie i zostawia lawę na 25 s, więc miejsca ubywa. Przed szarżą płyty unoszą się falą (1 s). Wabiąc ją, gracz decyduje, gdzie powstanie ślad.
2. **Faza 2 (poniżej 65%), podział.** Rozpada się na trzy kopie. Prawdziwa ma rdzeń, który bije wolniej i jaśniej. Rozbite kopie zastygają w głazy, za którymi można się schować.
3. **Faza 3 (poniżej 35%), skorupa.** Twardnieje, kule się odbijają. Skorupę rozbija zimno: rzucona Coldglass Flask albo zwabienie pod **zimną strużkę** kapiącą ze stropu areny. Potem z pęknięć tryska magma, a rdzeń jest odsłonięty na 6 s (×2). Skorupa odrasta po 20 s.

Strużki są na arenie zawsze, więc bossa da się pokonać bez mini-bossa.

**Nagroda:** nasiono **Ember Seed** ×3, **Vurra's Crown** (trofeum), odblokowanie etapu 2. Latarnia ląduje na arenie.

### Przedmioty

| Co | Skąd | Co daje |
|---|---|---|
| **Magma Ore** (ruda) | żyły przy lawie, 8–12 na mapę, przytrzymane E | Heat Shield, później kuźnia |
| **Coldglass Shard** | jezioro, 6–8 na mapę | Coldglass Flask |
| **Heat Shield** | projekt na Cinder Island; warsztat: 4 Magma Ore + 2 Frost Core | lawa i ślady parzą o połowę słabiej, skorupa trzyma 2× dłużej |
| **Coldglass Flask** | projekt od Pale Lurkera; warsztat: 2 Coldglass Shard = 3 sztuki | rzut: gasi ślad, robi kładkę z zastygłej lawy na 8 s, rozbija skorupę |
| **Lantern Fungus** (uprawa) | Pale Lurker | oświetla grządki bez prądu; plon do dania **Glowcap Broth** (latarka świeci dalej przez całą wyprawę) |
| **Ember Seed** (uprawa) | Vurra | rzucony wyrasta w ognisty krzak, który podpala wrogów |

- **Geothermal Generator** z brainstormu czeka, bo w bazie nie ma jeszcze energii (decyzja #11 w [ToDo.md](../ToDo.md)).
- **Mining Drill** przesuwam do etapu 2, razem z kuźnią.

## Etapy 2 i 3: zarys

| | Etap 2 „Popielny Półwysep” | Etap 3 „Serce Kuźni” |
|---|---|---|
| Miejsce | powierzchnia: czerwona ziemia, popiół, cytadele | wnętrze cytadeli w zboczu wulkanu |
| Zasada (propozycja) | forty do ominięcia albo zdobycia, gejzery w rytmie | rytm młotów i przepływ lawy, którą można przekierować |
| Mini-biom | Ostatni Gaj, Clearcutter | Zamarznięta Komnata, Chained Frost Elemental 🤝 |
| Boss | Warlord Gharrak, 4 fazy | Magmathor, 5 faz |
| Nowy koszt | **osobna mapa pod gołym niebem**, budowle, przeciwnicy z bronią | wnętrza z modułów, łańcuchy, wielka arena |

W Szczytach etapy 2 i 3 dokładały zawartość do tej samej mapy. Tutaj etapy 2 i 3 potrzebują nowych map, więc będą wyraźnie większe niż w Szczytach.

## Kolejność robienia

1. **Szkic nastroju** w Blenderze (`tools/blender/lava_caves_sketch.py`): lądowisko w szybie, czytanie lawy, Wielki Lawospad, Cinder Island, jezioro, komora Vurry, mapa z góry, GIF płynącej lawy. → **akceptacja**
2. **Próba techniczna** na szarych bryłach: podłoga i sufit z ziarna, kamera w korytarzu, pomiar klatek. Jeśli kamera albo wydajność zawiodą, zmieniamy wymiary przed modelowaniem.
3. **Mapa testowa** w grze, tylko w buildzie debug: teren, lawa, skorupa, rośliny, miejsca, wstrząsy, testy ziaren. Bez stworzeń. → **ocena w grze**
4. **Szkice stworzeń i bossów** z GIF-ami ruchu i osobny plan `Jaskinie_Lawowe_etap1.md` z poprawionymi liczbami. → **akceptacja**
5. **Budowa etapu 1** w sześciu krokach, każdy z testem i zrzutami:
   1. reakcje na światło, reżyser z filtrem drogi, Skitterlings i Slagcrawler,
   2. Ashveil, Arcwhip, Flare Lily, Emberfly,
   3. Magma Ore, Cinder Island, Heat Shield,
   4. Jezioro, Pale Lurker, Coldglass Flask,
   5. Lantern Fungus i Glowcap Broth w bazie,
   6. Vurra, nagrody, baza danych, test całego etapu.

**Gotowe, gdy:** na 200 ziarnach da się dojść z lądowiska do jeziora, Cinder Island i areny bez wchodzenia na lawę, cały zestaw `tests/run_tests.ps1` przechodzi, a pomiar daje co najmniej 60 kl./s.

## Gdzie to wejdzie w kod

**Nowe pliki** (wzór: Szczyty):
- `scripts/fx/lava_terrain.gd`, `lava_ceiling.gd`, `lava_details.gd`, `lava_props.gd`, `lava_landmarks.gd`, `lava_mood.gd`,
- `scripts/world/ember_gen.gd`,
- `scripts/expedition/lava_expedition.gd`, `lava_crust.gd`, `light_sense.gd` i klasy stworzeń,
- `art/materials/lava_flow.gdshader`, `lava_rock.gdshader`, `heat_haze.gdshader`,
- `scenes/levels/expedition_lava.tscn`,
- `tests/test_lava`, `test_lava_seeds`, `_lava_shots`, `_lava_bench`.

**Zmiany we wspólnych plikach:**
- `scripts/main.gd` i `scripts/ui/expedition_prep.gd`: cel „Lava Caves”,
- `scripts/autoload/game_state.gd`: dostęp i poziomy,
- `scripts/fx/day_night.gd`: parametr `cave` (brak słońca, stała ciemność),
- `scripts/expedition/spawn_director.gd`: grupy i filtr drogi,
- `scripts/data/codex.gd`, `recipes.gd`, `meals.gd`, `plant_catalog.gd`: wpisy, przepisy, uprawy.

W tym samym folderze pracują teraz inne sesje i jest dużo niezapisanych w gicie zmian. Dlatego kroki 1–2 używają tylko nowych plików, a wspólne ruszamy dopiero w kroku 3, małymi edycjami.

## Pytania do autora

1. **Układ etapów:** etap 1 pod ziemią, etap 2 na powierzchni, etap 3 w cytadeli, jak w [Biomy_etapy.md](Biomy_etapy.md). Zostaje? Propozycja: tak.
2. **Zasada etapu 1:** światło i czytanie lawy, bez paska gorąca. Propozycja: tak.
3. **Mini-biom:** Jezioro Zimnego Kryształu czy Siarkowy Ogród? Propozycja: jezioro, bo chłód mocniej kontrastuje z lawą.
4. **Robot:** czy w Jaskiniach ma być ślad robotów, np. ręka wystająca z zastygłej lawy? Fabuły nie wymyślam. Bez decyzji zostaje Cinder Island.
5. **Nazwy:** Slagcrawler, Skitterlings, Ashveil, Arcwhip, Emberfly, Coldglass Flask. Zostają na czas szkiców?

## Stan na 2026-12-20

- **Szkic nastroju gotowy do oceny:** [Jaskinie_Lawowe_szkic.md](Jaskinie_Lawowe_szkic.md), osiem kadrów i GIF (`art/source/sketches/lava_*`), źródło `art/source/lava_caves.blend`.
- **Następny krok po akceptacji:** próba techniczna na szarych bryłach, tylko w nowych plikach.
- **Shadery** wdraża ta sama sesja według [Shadery_dla_biomow.md](Shadery_dla_biomow.md).
- **Kolejność wpinania do gry:** Pustynia, Rozlewiska, Kaniony, Jaskinie, Wyspy, Trawa. Do swojej kolejki Jaskinie nie zmieniają plików wspólnych.

Ponowny render (PowerShell, z folderu projektu; na końcu można podać tylko wybrane kadry, np. `-- light island`):

```powershell
& "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/lava_caves_sketch.py
```
