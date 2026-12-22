# Pływowe Rozlewiska: plan biomu

> **Wygląd od 2026-12-22:** obowiązuje [Styl_graficzny.md](Styl_graficzny.md). Szkic nastroju i paleta powstały wcześniej, w starym wyglądzie: układ mapy i zasady gry zostają, wygląd trzeba dopasować do kadrów wzorcowych i pokazać autorowi od nowa. Kraina dostaje jeden kolor rządzący i jeden akcent.

Notatka z 2026-12-19. **Zaakceptowany 2026-12-19 („Akceptuję, szkicuj”, odpowiedzi na pytania: jak w propozycjach).** Szkic nastroju: [Plywowe_Rozlewiska_szkic.md](Plywowe_Rozlewiska_szkic.md). W grze jeszcze nic z tego nie ma. Opiera się na [Biomy_etapy.md](Biomy_etapy.md) (sekcja 11), [Biomy_brainstorm.md](Biomy_brainstorm.md) (sekcja 11) i [Potwory_i_rosliny_brainstorm.md](Potwory_i_rosliny_brainstorm.md). Nazwy w grze po angielsku.

Szczegółowo rozpisany jest etap 1 „Między Przypływami”. Etapy 2 i 3 są zarysowane, bo w Szczytach każdy etap dostawał własny plan dopiero po skończeniu poprzedniego.

## Jak powstawały poprzednie poziomy i co z tego bierzemy

Kolejność była zawsze ta sama: szkic nastroju w Blenderze → mapa testowa w grze bez stworzeń → plan rozgrywki ze szkicami stworzeń → budowa w 6–7 krokach, każdy ze zrzutami i testem. Między etapami była akceptacja autora.

- **Las:** teren losowany przy każdej wyprawie i reżyser przeciwników (`SpawnDirector`).
- **Bagna:** najbliższy krewny. Bierzemy wodę z głębokością czytaną z tekstury wysokości, linię brzegu, brodzenie i wynurzanie się stworzeń.
- **Szczyty:** wspólna klasa terenu (`BiomeTerrain`), generator detali z ziarna i jedna mapa dla wszystkich trzech etapów. Tutaj też jedna mapa wystarczy na trzy etapy.

Późniejsze uwagi autora, które obowiązują od początku:
- nic nie prowadzi do bossa,
- stworzenia są obce, nie ziemskie, i nie wyglądają jak maszyny, a rośliny nie mają twarzy,
- każdy wróg ma mały czuły punkt ([Wrogowie_zasady.md](Wrogowie_zasady.md)),
- mapa ma co najmniej 300–400 m boku, dużo szczegółów i wszystko się rusza.

## Największa różnica: woda, która się podnosi

Na Bagnach woda stoi na stałej wysokości, a pod głębią leży niewidzialne dno, więc farmer nigdy nie traci gruntu. Tutaj poziom wody zmienia się o ok. 3 m i **ta sama mapa ma dwa kształty**.

**Propozycja:**
- **Jeden zegar przypływu** (`TideClock`): czysta logika, z której poziom wody czytają skrypty, stworzenia i shadery. To, co widać, zawsze zgadza się z zasadami.
- **Prawdziwe dno** zamiast niewidzialnego. Gdy woda sięga powyżej piersi (1,15 m), farmer **pływa po powierzchni**. Animacje pływania są już w bibliotece, z której korzysta farmer (`Swim_Idle_Loop`, `Swim_Fwd_Loop`).
- **Bez nurkowania w etapie 1.** Kamera pod wodą, oddech i podwodne światło to osobna praca na etap 2.

| Ryzyko | Jak je ograniczamy |
|---|---|
| Wydajność: samo Bagno z odbiciami w wodzie zajmuje 14–16,5 ms, czyli prawie cały budżet | woda bez odbić całej sceny: kolor z głębokości, niebo i piana liczone w shaderze; pomiar przed mapą testową |
| Przypływ zabija bez ostrzeżenia | zapowiedź 20 s, woda podnosi się przez 40 s, a z każdego miejsca dna jest najwyżej 40 m do suchego azylu (sprawdza test) |
| Czekanie na odpływ jest nudne, a zasada projektu brzmi „żadnego czekania” | przypływ też otwiera drogi: wypływa się na półki, których nie da się dosięgnąć pieszo |
| Pływanie psuje się ze stworzeniami i rzucanymi roślinami | stworzenia dostają jedno zapytanie o podłoże albo taflę; nasiona rzucone do wody unoszą się i rosną jako pływające |
| Znajdźki na dnie są pod wodą | woda je zabiera i po odpływie odsłania nowe, w innych miejscach |

Cel wydajności jak w Szczytach: co najmniej 60 kl./s na GTX 1050 w 1920 × 1080.

## Etap 1 „Między Przypływami”

### Nastrój: „morze oddycha”

- **Paleta (propozycja sprzed nowego stylu):** perłowy piasek z różowym odcieniem, mleczny turkus wody, koralowe i żółte akcenty, ciemnofioletowe skały. Niebo szerokie i jasne.
- **Kontrast:** Bagno jest ciemne, mętne i stoi w miejscu. Tu woda jest czysta, jasna i ciągle w ruchu.
- **Odpływ** to lśniąca równina z kałużami, w których odbija się niebo. **Przypływ** to archipelag małych wysp.
- **Wszystko się rusza:** fale podchodzą pod brzeg, piana zostaje na piasku, wodorosty kładą się z prądem, mokry piasek powoli matowieje, na dnie drżą wzory światła.
- **Noc:** linia wody świeci na błękitno, a kroki na mokrym piasku rozbłyskują. Pełny świecący przypływ zostaje na etap 3.

### Główna zasada: rytm przypływu

Pełny cykl trwa 4 min 20 s. Liczby są na start, do strojenia.

| Faza | Czas | Poziom wody | Co się dzieje |
|---|---|---|---|
| **odpływ** | 100 s | −1,5 m | otwarte dno: perły, muszle, skróty, Wrak dostępny pieszo |
| **przypływ rośnie** | 40 s | −1,5 → +1,5 m | czoło piany idzie przez niziny, stworzenia z dna się chowają |
| **wysoka woda** | 80 s | +1,5 m | suche są tylko wyspy; pływasz na wyższe półki |
| **woda opada** | 40 s | +1,5 → −1,5 m | zostają kałuże z uwięzioną zdobyczą |

- **Wskaźnik na HUD** od początku: mały łuk z poziomem wody i kierunkiem. Bez niego zasada byłaby loterią.
- **Zapowiedź w świecie** 20 s przed wodą: **Tidebell** zamyka klosze, kałuże drżą, w oddali widać białą linię. Dźwięk robi autor, ale każda informacja jest też widoczna.
- **Pływanie:** prędkość ×0,5, bez strzelania i dashu. Nie zabiera Kondycji, ale w wodzie polują inne stworzenia niż na piasku.
- **Przebudzenie:** od 50 wysoka woda trwa dłużej (100 s), od 75 odpływ jest krótszy (70 s). Wysokość wody się nie zmienia, więc azyle i lądowisko zawsze zostają suche.

### Czytanie dna

| Co widać | Co to znaczy | W grze |
|---|---|---|
| jasny, suchy piasek, trawa | nigdy nie zalewa | azyl, pełna prędkość |
| pas muszli i wodorostów | dotąd sięga wysoka woda | granica azylu |
| ciemny, błyszczący piasek | zalewa w każdym cyklu | pełna prędkość, pilnuj zegara |
| gładka, lśniąca plama bez muszli | grząski piasek | ×0,5 |
| granatowa rynna | woda także przy odpływie | pływanie |

### Mapa

400 × 400 m, z jednej strony otwarte morze. Ok. 55–60% mapy zalewa się przy wysokiej wodzie. Układ jest losowany, obracany i odbijany z ziarna.

- **Lądowisko:** wydma na największej wyspie, zawsze sucha, z widokiem na rozlewisko.
- **12–16 wysp-azylów** i niskie łachy między nimi. Przy odpływie wszystko łączy się w jedną równinę.
- **Rynny:** 2–3 kręte kanały, które nigdy nie wysychają.
- **Namorzyny Rootline:** korzenie jak mosty, jedyna sucha droga między niektórymi wyspami przy wysokiej wodzie. Chodzi się po nich jak po korzeniach olbrzymów na Bagnach.
- **Skalne stoły** z półkami na wysokości +1,8 m: lepsze znajdźki, dostępne tylko z wody.
- **Wrak „Nadziei”:** mini-biom, co najmniej 100 m od lądowiska.
- **Zatoka Old Clackera:** arena, płytka misa o promieniu ok. 28 m, bez drogowskazów.
- **Zatopiona Latarnia** stoi na horyzoncie już w etapie 1. Wejść da się dopiero w etapie 3.

### Rośliny i obiekty

| Nazwa | Wygląd | Rola |
|---|---|---|
| **Tidebell** | kępa klosz-dzwonów na giętkich łodygach; zamykają się przed przypływem, nocą świecą | zapowiedź w świecie |
| **Rootline** | drzewo na wysokich, splecionych korzeniach z solnymi naroślami | mosty i azyle |
| **Jellyleaf** | drzewo z półprzezroczystymi, falującymi liśćmi; przy hałasie odrywają się i odlatują | nastrój, rozrzuca Bubble Seed |
| **Kelp** | długie wstęgi: przy odpływie leżą, w wodzie stoją | wypełnienie, potem uprawa |
| **Saltbloom** | białe tarasy kryształków soli w kształcie rozet | źródło soli |
| muszle, gąbki, kałuże, kamienie z koralem | z generatora, w grupach | gęsty detal dna |

### Stworzenia

Reżyser bez zmian zasad (limit 12, poza kamerą, +2 Przebudzenia za zabicie), ale ma **dwie listy: na odpływ i na wysoką wodę**. Na piasku stwór wygrzebuje się spod kopczyka, w wodzie się wynurza.

| Stworzenie | Życie | Koszt | Kiedy | Plan ciała i ruch | Co robi | Czuły punkt |
|---|---|---|---|---|---|---|
| **Flipfan** (3–5) | 16 | 4 | odpływ | dwa wachlarze spięte zawiasem; przerzuca się z jednego na drugi | salto na gracza i klapnięcie (8) | perła między wachlarzami |
| **Shocktwig** (1–2) | 40 | 7 | odpływ | trójnóg z jednym napiętym ramieniem-sprężyną | błysk (1 s), potem fala uderzeniowa na 8 m: 12 i odrzut; rozbija też skały z łupem | świecący staw ramienia |
| **Pearlsnare** | – | stały | odpływ | rozłożona pod piaskiem gwiazda z płatów, nad nią fałszywa perła | zamyka się na 2,5 s (12); 3 dashe uwalniają. Fałszywa perła **pulsuje**, prawdziwa nie | – (pułapka) |
| **Ripcoil** (1) | 70 | 14 | wysoka woda | spiralna wstęga, która wkręca się w wodę i robi wir | wciąga pływającego (4 s), w środku kąsa (18); z brzegu niegroźny | oko w środku spirali |
| **Tidechain** (1–2) | 30 | 6 | wysoka woda | dryfujący łańcuch świecących pęcherzy | parzy przy dotyku (6); strzał rozcina go na krótsze kawałki. Przy odpływie leży i gaśnie | największy pęcherz |
| **Bubbling** | – | otoczenie | zawsze | stado żywych baniek | nieszkodliwe; popchnięte niosą lekkie znajdźki | – |

### Scrap King (mini-boss, opcjonalny, Wrak „Nadziei”)

**Wrak:** przechylony transportowiec kolonii na łasze. Rdza, migające lampy, rozsypane kontenery. Przy odpływie wchodzi się wyrwą od dołu, a przy wysokiej wodzie wpływa się na górny pokład. Od Arki w Szczytach różni się tym, że jest rozdarty i otwarty na niebo, bez osobnego wnętrza, a ładownię zalewa przypływ.

**Wygląd:** w [Biomy_etapy.md](Biomy_etapy.md) to król szczurów. Nasz ma być obcy: kłąb kilkunastu małych stworzeń zrośniętych wstęgami, który nosi na sobie złom jak muszlę. Żywe ciało widać w szparach, żeby nie wyglądał na robota. Życie 380.

1. **Faza 1, złodziej.** Krąży po kontenerach, rzuca złomem (12) i kradnie przedmiot z plecaka. Trafiony upuszcza go od razu.
2. **Faza 2 (poniżej 50%), rozpad.** Kłąb dzieli się na trzy. Świeci tylko ten z sercem. Gdy wraca woda, wszystkie uciekają na górny pokład i tam znów się łączą.

**Nagroda:** skradzione rzeczy, **Colony Scrap** ×4, projekt **Bubble Sling**, strona **Captain's Log**. Tekst dziennika pisze autor, do tego czasu wpis ma znaki zapytania, jak Ark Log.

### Old Clacker (boss, 3 fazy, Zatoka)

Młody kolos, ok. 7 m: pięć grubych nóg wokół kopuły z żywej rafy, z przodu dwie nierówne kleszcze. Jedna jest szeroka jak tarcza, druga to długi młot. Rzecz znajoma to kleszcze i ich klekot, a reszta nie przypomina kraba. Życie 800. Mniejszy kuzyn Thalassora z etapu 3.

**Przypływ jest częścią walki.** Na arenie zegar przechodzi na jej rytm, żeby fazy zawsze zgadzały się z wodą.

1. **Faza 1, fale (woda po kolana).** Uderza młotem, po płyciźnie idzie fala do przeskoczenia (14). Klekot (1 s) zapowiada cięcie z boku (20).
2. **Faza 2 (poniżej 65%), odpływ.** Zakopuje się. Wędruje za graczem kopczyk z bąblami, zatrzymuje się na 1 s, potem wyskok (24). Na skalnych płytach nie wyskoczy. Po chybionym wyskoku leży odsłonięty przez 4 s.
3. **Faza 3 (poniżej 35%), powrót wody.** Pancerz pęka, w szczelinach świeci ciało (×2). Woda sięga pasa i spowalnia gracza, ale unosi też płaty jego skorupy: to ruchome podesty.

Tarcza zasłania czuły punkt, czyli jasny narząd pod brzegiem kopuły. Odsłania go każdy zamach młotem.

**Nagroda:** nasiona **Kelp** ×3, **Clacker Plate** ×2 (trofeum i materiał), odblokowanie etapu 2. Latarnia ląduje na arenie.

### Przedmioty

| Co | Skąd | Co daje |
|---|---|---|
| **Salt** | Saltbloom, 8–12 na mapę, przytrzymane E | Salted Stew, później konserwowanie |
| **Pearl** | muszle na dnie przy odpływie, 6–10 na cykl | Bubble Sling, handel, później Pearl Lens |
| **Colony Scrap** | Wrak, 6–8 na mapę, i Scrap King | Fins, później pojazdy |
| **Fins** | projekt na najwyższym skalnym stole; warsztat: 3 Colony Scrap + 2 Toxin Gland | pływanie ×0,5 → ×0,8, wir ciągnie słabiej |
| **Bubble Sling** | projekt od Scrap Kinga; warsztat: 2 Pearl + 1 Salt = 3 sztuki | rzut: bańka unosi wroga na 4 s; w wodzie robi pływający podest na 10 s |
| **Kelp** (uprawa) | Old Clacker | rośnie tylko w Rice Paddy; plon to pasza i składnik |
| **Salted Stew** | kuchnia: 1 Kelp + 1 Salt | pływanie szybsze o 25% i +20 maks. Kondycji na wyprawie |

Przesunięte względem brainstormu:
- **Snorkel** → etap 2, razem z nurkowaniem. W etapie 1 zastępują go Fins.
- **Tide Clock** → nagroda w etapie 3, jak w opisie etapów. Wskaźnik na HUD jest od początku.
- **Repair Kit** → gdy będzie co naprawiać. W grze nie ma jeszcze psujących się maszyn.

## Etapy 2 i 3: zarys

| | Etap 2 „Prądy” | Etap 3 „Fala” |
|---|---|---|
| Miejsce | ta sama mapa, głębsze rynny i rafa | ta sama mapa, otwarta Latarnia |
| Zasada | prądy niosą i porywają; dochodzi nurkowanie i oddech | co kilka minut tsunami: zdążyć na wysokie miejsce |
| Mini-biom | Rafa Koralowej Myśli, Coral Mind Avatar | Zatopiona Latarnia, The Lightkeeper's Wraith |
| Boss | The Abyssal Squid, 3 fazy | Thalassor, the Tidebreaker, 4 fazy |
| Nowy koszt | **nurkowanie** (kamera, oddech, światło pod wodą) | Jet Skiff, ruchomy grzbiet Thalassora |

Rzadki mini-biom Głębia Bulgotu (Gurglings) wymaga nurkowania, więc dopiero po etapie 2.

## Kolejność robienia

1. **Szkic nastroju** w Blenderze (`tools/blender/tidal_shallows_sketch.py`): ten sam widok z lądowiska przy odpływie i przy wysokiej wodzie, czytanie dna, namorzyny, Wrak, Zatoka, noc, mapa z góry w obu stanach, GIF pełnego cyklu. → **akceptacja**
2. **Próba techniczna** na szarym terenie: zegar, ruchoma woda, pływanie i wyjście na brzeg, pomiar klatek. → **autor przepływa się w grze**
3. **Mapa testowa** w grze, tylko w buildzie debug: teren, woda, rośliny, Wrak, wskaźnik, testy ziaren. Bez stworzeń. → **ocena w grze**
4. **Szkice stworzeń i bossów** z GIF-ami ruchu i osobny plan `Plywowe_Rozlewiska_etap1.md` z poprawionymi liczbami. → **akceptacja**
5. **Budowa etapu 1** w sześciu krokach, każdy z testem i zrzutami:
   1. dwie listy reżysera, Flipfan i Tidechain,
   2. Shocktwig, Ripcoil, Pearlsnare, Bubblings,
   3. Salt, Pearl, znajdźki wymieniane przez wodę, Fins,
   4. Scrap King, Colony Scrap, Bubble Sling, Captain's Log,
   5. Kelp i Salted Stew w bazie,
   6. Old Clacker, nagrody, baza danych, test całego etapu.

**Gotowe, gdy** na 200 ziarnach:
- przy odpływie da się dojść z lądowiska do Wraku i Zatoki bez pływania,
- z każdego miejsca dna jest najwyżej 40 m do azylu,
- lądowisko i azyle są suche przy najwyższej wodzie.

Do tego cały zestaw `tests/run_tests.ps1` przechodzi, a pomiar daje co najmniej 60 kl./s w obu stanach wody.

## Gdzie to wejdzie w kod

**Nowe pliki** (wzór: Bagna i Szczyty):
- `scripts/fx/tidal_terrain.gd`, `tidal_water.gd`, `tidal_details.gd`, `tidal_props.gd`, `tidal_landmarks.gd`,
- `scripts/world/shore_gen.gd`,
- `scripts/expedition/tidal_expedition.gd`, `tide_clock.gd` i klasy stworzeń,
- `art/materials/tidal_water.gdshader`, `tidal_floor.gdshader`,
- `scenes/levels/expedition_tidal.tscn`,
- `tests/test_tidal`, `test_tidal_seeds`, `_tidal_shots`, `_tidal_bench`.

`tide_clock.gd` liczy fazę i poziom z samego czasu, bez sceny, jak `Warmth`, żeby test mógł go sprawdzić.

**Zmiany we wspólnych plikach:**
- `scripts/player/player.gd` i `player_animator.gd`: pływanie (dziś grawitację wyłącza tylko wspinaczka),
- `scripts/fx/shader_globals.gd`, `common.gdshaderinc`: parametr `tide`; przy wyjściu z biomu wraca do wartości domyślnej,
- `scripts/expedition/spawn_director.gd`: grupy zależne od wody,
- `scripts/ui/expedition_hud.gd`: wskaźnik przypływu,
- `scripts/fx/day_night.gd`: niebo i mgła wybrzeża,
- `scripts/main.gd`, `scripts/ui/expedition_prep.gd`, `scripts/autoload/game_state.gd`: cel „Tidal Shallows”,
- `scripts/data/codex.gd`, `recipes.gd`, `meals.gd`, `plant_catalog.gd`: wpisy, przepisy, uprawa.

Bagno zostaje bez zmian: ma własne stałe poziomu wody i własny shader.

**Praca równoległa:** w tym samym folderze powstają plany innych biomów ([Jaskinie Lawowe](Jaskinie_Lawowe_plan.md), [Morze Nucącej Trawy](Morze_Nucacej_Trawy_plan.md) i kolejne), a wszystkie zmienią te same wspólne pliki. Szkic używa tylko nowych plików, ale **próba techniczna dotyka już `player.gd`**, bo bez pływania niczego nie sprawdzi. Od kroku 2 powinien iść naraz tylko jeden biom.

## Pytania do autora

1. **Zasada etapu 1:** przypływ i odpływ w cyklu ok. 4 min, ze wskaźnikiem na HUD. Propozycja: tak.
2. **Pływanie:** po powierzchni w etapie 1, nurkowanie dopiero w etapie 2. Propozycja: tak.
3. **Mini-biom:** Wrak „Nadziei” czy Namorzyny Tidekeeperów (wioska)? Propozycja: Wrak, bo wioskę ma już Las. Namorzyny i tak są na mapie jako mosty.
4. **Fabuła:** co wiózł Wrak, skąd się tu wziął i czy łączy się z robotami? Nie wymyślam tego. Do Twojej decyzji dziennik ma znaki zapytania.
5. **Nazwy:** Flipfan, Shocktwig, Pearlsnare, Ripcoil, Tidechain, Bubbling, Scrap King, Fins, Bubble Sling. Zostają na czas szkiców?

## Stan na 2026-12-19

Plan zaakceptowany, szkic nastroju czeka na ocenę autora. Pliki, komenda do wznowienia renderu i następne kroki: [Plywowe_Rozlewiska_szkic.md](Plywowe_Rozlewiska_szkic.md), sekcja „Stan na 2026-12-19”.
