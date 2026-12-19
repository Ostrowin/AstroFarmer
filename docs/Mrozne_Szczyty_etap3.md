# Mroźne Szczyty, etap 3 „Noc Polarna”: rozgrywka

Notatka z 2026-12-18. **Zaakceptowany 2026-12-19 („akceptuję. lets go ;)”, odpowiedzi na pytania: jak w propozycjach) i zrobiony w grze: wszystkie 6 kroków.** Szkice: `art/source/sketches/peaks_stage3_*.png`, zrzuty z gry: `peaks_ingame_3*.png` (`tests/_peaks3_shots.tscn`), modele: `tools/blender/peaks_models3.py`, test: `peaks3`. Rozwija [Biomy_etapy.md](Biomy_etapy.md) (Szczyty, etap 3) i [Mrozne_Szczyty_etap2.md](Mrozne_Szczyty_etap2.md). Nazwy w grze po angielsku.

**Decyzje autora z 2026-12-18:**
- Bez wiecznej nocy z zorzą i bez zamarzającej broni. Dzień i noc są jak w etapach 1–2, a zwykłe noce z zorzą zostają.
- Zostaje trzeszczący lodowiec i to, co drąży w nim tunele.
- Nazwa etapu zostaje: „Noc Polarna”.

Stwory według zasad wyglądu v2 z [Postacie_plan.md](Postacie_plan.md): obcy plan ciała, obcy ruch, obcy materiał, jedna rzecz znajoma, własny podpis świecenia. Robimy je jak w etapach 1–2, skryptami Blendera.

## Co w grze jest inaczej niż w planie

- **Tunele:** 3 (nie 3–4). Z góry wskakuje się przez wytopiony otwór na zaspę, na dole wychodzi się przez portal i rampę. Na stromych mapach górny tunel bywa krótki (ok. 20 m).
- **Lodowiec** jest też dłuższy o ok. 30 m, żeby tunele i linie zmieściły się pod stromym czołem.
- **Arka:** wnętrze nie mieści się w kadłubie, więc leży osobno pod mapą, a wejście w wyrwę przenosi gracza (ekran na chwilę ciemnieje).
- **Płyta lodu** ma 42 m zamiast 46 m, wokół niej jest brzeg z ciepłymi szczelinami.
- **Wentyl reaktora:** strzela się w cały reaktor, nie w mały wentyl.
- **Cryo Rifle** robi krę tylko w jeziorze Hjaltara (na bagnie jeszcze nie).
- **Dla autora:** teksty 4 stron Ark Log (w bazie danych „???”), po co były kapsuły w komorach, co odblokowuje koniec Szczytów.

### Gdzie to jest w kodzie

| Co | Plik |
|---|---|
| cały etap | `scripts/expedition/peaks_stage3.gd` (rozszerza `PeaksStage2`) |
| teren pod lodem, pokrywy | `scripts/fx/glacier_ice.gd` |
| przesunięcia, seraki, tunele | `glacier_shift.gd`, `falling_serac.gd`, `ice_tunnel.gd` |
| stwory, sieć | `thawborer.gd`, `rimeweaver.gd`, `rime_web.gd` |
| Arka, Mimic | `frozen_ark.gd`, `mimic_crew.gd`, `mimic_shell.gd`, `mimic_true.gd` |
| Hjaltar, płyta, groby | `hjaltar.gd`, `wyrm_rig.gd`, `glacier_wyrm.gd`, `ice_plate.gd`, `ice_tomb.gd` |
| zamrażanie, pylon | `cryo_status.gd`, `scripts/farm/cryo_pylon.gd` |

## Krótko: jak się gra

1. **Ta sama góra, ale lodowiec żyje.** Mapa losowana jak w etapach 1–2, z tymi samymi miejscami (Parujące Źródła, zamarznięty robot, szlak). Lodowiec jest szerszy i trzeszczy: co kilka minut otwierają się w nim nowe szczeliny, a seraki się przewracają. Pod lodowcem biegną **tunele**, a w lodzie porusza się coś ogromnego.
2. **Wychłodzenie zostaje** (pasek Warmth). Dochodzą dwie nowe zasady:
   - **trzeszczący lodowiec**: zapowiedź, nowe szczeliny, przewracające się seraki,
   - **tunele i to, co je drąży**: skróty bez wiatru, Thawborery i przejścia Hjaltara pod lodem.
3. **Z etapu 2 zostaje:**
   - zamiecie (rzadziej) z Echoveilami,
   - lawiny od hałasu,
   - cienki lód.
4. **Reżyser:** stwory z etapów 1–2 i dwa nowe, **Thawborer** (pod lodem i w tunelach) i **Rimeweaver** (przy nowych szczelinach).
5. **Co można robić:**
   - zejść do tuneli po Frost Core i na skróty,
   - wejść do **Arki w Lodowcu** i pokonać **The Mimic Crew** (mini-boss, opcjonalny),
   - zbierać **Ark Alloy** i strony **Ark Log**,
   - wejść na płytę lodu w kotle na szczycie i pokonać **Hjaltara** (boss).
6. **Koniec:** ewakuacja z latarni albo po pokonaniu bossa latarnia ląduje na brzegu kotła.

## Zasady etapu

### Trzeszczący lodowiec (szkic: `peaks_stage3_5a_glacier.png`)

- Lodowiec jest szerszy niż w etapach 1–2 (ok. 50 m zamiast 32 m), a w górnej części stoi **pole seraków**: wysokich, kanciastych bloków lodu.
- Na lodowcu jest 6–8 **linii przesunięć** (losowane z ziarna mapy). Pierwsze przesunięcie przychodzi po 90–150 s, kolejne co 2,5–4 min.
- **Zapowiedź (4 s):** lodowiec trzeszczy, obraz lekko drży, a wzdłuż 1–2 linii pojawiają się **świecące błękitne pęknięcia** z odgałęzieniami.
- **Potem:**
  - wzdłuż linii otwiera się **nowa szczelina** (3,5 m, wyjście rampą jak w etapie 1). Kto stoi na linii, wpada do szczeliny (5 obrażeń, jak przy cienkim lodzie),
  - 1–2 **seraki się przewracają**. Zapowiedź: serak przechyla się i pęka (1,5 s), a na lodzie pojawia się ciemny cień z błękitną obwódką tam, gdzie upadnie. Trafienie: 25 obrażeń. Przewrócony serak zostaje jako przeszkoda i osłona,
  - w ścianach nowej szczeliny odsłaniają się 1–2 **żyły Frost Core**, więc po przesunięciu warto zajrzeć do nowej szczeliny.
- Każda linia otwiera się raz na wyprawę, najwyżej 4 na wyprawę. Mapa zmienia się więc w trakcie wyprawy, a nie tylko między wyprawami.

### Tunele i to, co je drąży (szkice: `peaks_stage3_5b_tunnel.png`, `peaks_stage3_5a_glacier.png`)

- Pod lodowcem biegną 3–4 **tunele** po 40–80 m. Wejścia to okrągłe, wytopione otwory ze szklistym brzegiem i parą.
- **W środku:**
  - ściany z niebieskiego lodu przepuszczają światło,
  - nie ma wiatru, więc wychłodzenie jest zwykłe (×1) nawet w zamieci,
  - w ścianach są 2–3 żyły Frost Core, zamarznięte kamienie i obce kości,
  - co ok. 15 m jest **wnęka**,
  - z sufitu zwisają sople.
- Tunele to skróty między częściami lodowca, np. pod polem seraków albo do Arki. **Żaden nie prowadzi do areny.**
- W tunelach mieszkają **Thawborery**.
- **Coś drąży:** przez całą wyprawę pod lodowcem przemieszcza się Hjaltar. Przez 2–3 **okna czystego lodu** na mapie widać jego cień i świecące rdzenie. Porusza się losowo między tunelami i nie prowadzi do areny. Nie da się go zaatakować.
- **Przejście przez tunel:**
  - zapowiedź (4 s): tunel drży, z sufitu sypie się szron, a z głębi przez ściany zbliża się błękitny blask,
  - trzeba wyjść z tunelu albo schować się we wnęce. Kto zostanie w przejściu, dostaje 30 obrażeń i zostaje odrzucony.

### Z etapu 2

- **Zamiecie:** co 5–7 min zamiast co 3–5 min, z Echoveilami jak dotąd. W tunelach i w Arce zamieci nie ma.
- **Lawiny od hałasu:** 2–3 stoki (mniej niż w etapie 2, bo część miejsca zajmuje szerszy lodowiec).
- **Cienki lód:** nad starymi szczelinami, bez zmian. Nowe szczeliny z przesunięć są od razu otwarte.

## Reżyser przeciwników

Ten sam co w etapach 1–2:
- śnieg pęka poza kamerą,
- znikanie ponad 90 m,
- +2 Przebudzenia za zabicie.

**Co się zmienia:**
- budżet punktów o 45% większy niż w etapie 1, limit 16;
- nigdy w Arce ani na lądowisku przez pierwsze 20 s;
- w tunelach tylko Thawborery i Puffmite;
- z etapów 1–2 zostają wszystkie stwory, a Frostskater żegluje teraz po szerszym lodowcu.

Szkic: `peaks_stage3_1_creatures_*.png`.

| Stworzenie | Życie | Koszt | Plan ciała i ruch | Co robi | Jak sobie radzić |
|---|---|---|---|---|---|
| **Thawborer** (2–3) | 35 | 7 | drążyciel (ok. 4 m po wysunięciu): teleskopowe ciało z siedmiu przeświecających kielichów wsuniętych jeden w drugi (wysuwa się i chowa jak luneta), w środku żarzący się pomarańczowy sznur ciepła, na brzegu każdego kielicha pierścień żaru i rzęski szronu, głowa z pięciu gorących palców wokół okrągłej paszczy z zębami; rzecz znajoma: otwiera się jak dłoń | płynie pod lodem (wybrzuszenie, pomarańczowy blask, para, za nim zamarzający ślad). Wyskakuje pod graczem: zapowiedź 1 s (gwiazda pęknięć, blask, para), 15 obrażeń i podrzut. Potem wysuwa się na 4 m i przez 3 s omiata gorącymi palcami (10 obrażeń), wreszcie chowa się i nurkuje | ruszać się po zapowiedzi; strzelać w głowę, gdy jest wysunięty (×2). Jego otwór paruje jeszcze 20 s i grzeje (+3 ciepła/s), więc zabity Thawborer to też chwila ciepła |
| **Rimeweaver** (1–2, przy nowych szczelinach) | 40 | 8 | unosząca się soczewka (ok. 2 m): spód ciemny, góra blada w liliowych plamach, pod przeźroczystą kopułką zwinięte fioletowe jądro, na szczycie rozeta siedmiu kryształowych ostrzy, na brzegu wieniec czternastu oczu-kropel i falbana, pod spodem osiem przędnych wici ze stawami i koralikami światła (w locie podkurczone jak palce); rzecz znajoma: tka jak pająk | po przesunięciu przylatuje do nowej szczeliny i rozpina nad nią **szronową sieć**. Po sieci da się przejść, ale spowalnia (×0,6), a kto stoi na niej 2 s, przykleja się (1 dash). Strzela nicią: zapowiedź 1,2 s (przędzidło świeci), potem farmer jest uwiązany (ruch ×0,5, −4 ciepła/s, 3 s, dash zrywa) | strzelać w przędzidło, gdy tka: opuszcza się i rozkłada wici na 2 s, a przędzidło przyjmuje ×2. Zabity zostawia sieć jako most do końca wyprawy |

- **Łup:** Frost Core (Thawborer 30%, Rimeweaver 40%).
- **Podpisy świecenia nocą:**
  - Thawborer: pomarańczowy sznur ciepła i żarzące się czubki palców (widać je też przez lód),
  - Rimeweaver: fioletowe oczy-krople i koraliki na wiciach,
  - Mimic: fioletowy szew skorupy, w prawdziwej postaci fioletowe serce i blade soczewki,
  - Hjaltar: błękitne rdzenie w bokach, fioletowe oczy na końcach sierpa i lodowa krawędź głowy.

## Miejsca

- **Lodowiec z polem seraków i liniami przesunięć**, opisany wyżej. Na szkicu są razem:
  - świecące pęknięcie przed otwarciem,
  - nowa szczelina,
  - sieć Rimeweavera,
  - przewracający się serak z cieniem,
  - otwór tunelu,
  - Thawborer pod lodem,
  - okno czystego lodu z Hjaltarem.
- **Tunele** (3–4), opisane wyżej.
- **Arka w Lodowcu (The Frozen Ark)**, mini-biom (szkice `peaks_stage3_5c_ark.png`, `5d_corridor.png`, `5e_reactor.png`). Jedna na mapę, wbita w bok lodowca w jednym z 3 możliwych miejsc (losowane):
  - **z zewnątrz:**
    - kadłub ok. 70 m, dziobem w lodzie, rufą w górze,
    - poszycie z prostokątnych blach z patyną i świecącymi szczelinami,
    - rzędy okien, z których część miga, a część zgasła,
    - płetwa grzbietowa, dwie pary połamanych skrzydeł bocznych i rufa rozchylona jak kwiat z pięciu płatów,
    - wszędzie sople i zaspy, a przy ziemi kadłub obejmuje lód;
  - **wejście:** wyrwa w burcie z wygiętymi blachami, z której bije ciepły blask i wypływa mgła;
  - **w środku:**
    - korytarz-pierścień (ok. 60 m): żebrowane ściany z ciemnego metalu w szronie, krata w podłodze, pasy świecących znaków (część zgasła), mrugające lampy i mgła przy podłodze,
    - **komory**: rzędy pustych kapsuł w szronie (do czego służyły, zdecyduje autor),
    - **sala reaktorów**: okrągła, z dwoma reaktorami w klatkach i rurami,
    - **mostek** z pasem okien w dziobie;
  - **ciepło:** w korytarzach nie ma wiatru, ale zimny metal daje ×0,5 wychłodzenia; w promieniu 5 m od reaktora jest +5 ciepła/s;
  - **znajdźki:** 6–8 kawałków **Ark Alloy** i 3 strony **Ark Log** (na mostku i w komorach).
- **Serce Lodowca (Glacier Heart)**, arena bossa w kotle na szczycie (szkice `peaks_stage3_5f_arena.png`, `5g_floes.png`):
  - kocioł z etapów 1–2 wypełnia płyta lodu (ok. 46 m) nad ciemnym jeziorem, w płycie są ciemne pęknięcia,
  - siedem seraków jako osłony,
  - na obrzeżu trzy ciepłe szczeliny z etapu 1 (+6 ciepła/s),
  - zamieci tu nie ma, a wiatr jest zwykły.

## The Mimic Crew (mini-boss, Arka)

Szkice: `peaks_stage3_2_mimic_*.png` (farmer, skorupa, skorupa z rdzeniem, prawdziwa postać), w miejscu: `5d_corridor.png` i `5e_reactor.png`.

Jedna istota w kilku ciałach. **Skorupy** to kopie kolonistów w skafandrach, jak w [Potwory_i_rosliny_brainstorm.md](Potwory_i_rosliny_brainstorm.md) (nr 166):
- całe w szronie, z ciemnym wizjerem, z grudami lodu na ramionach i hełmie i ze wstęgami szronu spływającymi z pleców,
- trochę krzywo stoją,
- skorupa z rdzeniem ma z przodu pęknięcie z fioletowym światłem, a u dołu wystają z niej wąsy wstęg.

**Prawdziwa postać** (ok. 3,4 m):
- cztery szczudła z hakami,
- nad nimi latarnia: przeźroczysta bańka z fioletowym sercem i wieńcem bladych soczewek-oczu,
- z góry snop dziewięciu wstęg z odciśniętym wzorem skafandra (paski, łaty, pomarańczowy pasek),
- z tyłu zwisają dwie połówki rozłupanej skorupy, jedna z wizjerem,
- pod spodem rzęski szronu.
- Rzecz znajoma: otwiera się jak strąk.

Życie 360.

1. **Faza 1, korytarze.**
   - W korytarzu i komorach stoją 4 „ocalali”. Podchodzą powoli i **powtarzają ruchy farmera z opóźnieniem**: stają, gdy on stoi, biegną, gdy biegnie.
   - Przy farmerze łapią: 2 s, 10 obrażeń, −10 ciepła.
   - **Skaner** [Q] (zasięg 18 m, już w grze) pokazuje prawdę:
     - pusta skorupa: „No life signs”,
     - skorupa z rdzeniem: „Life signs: ???”, a jej szew świeci przez 5 s i przyjmuje ×1,5.
   - Trafiona pusta skorupa pęka w chmurę szronu: −10 ciepła i mgła na 3 s. Po 10 s w ciemności wyrasta nowa.
   - Co 90 obrażeń w rdzeń gasną światła (1,5 s), a rdzeń przeskakuje do innej skorupy.
2. **Faza 2 (poniżej 50%), sala reaktorów.** Rdzeń ucieka do sali reaktorów, a ostatnia skorupa rozłupuje się jak strąk. Ataki:
   - **Echo strzału:** 0,6 s po strzale farmera po tej samej linii wraca fioletowy promień (10 obrażeń) tam, gdzie farmer stał. Trzeba więc strzelić i zejść z linii.
   - **Smagnięcie wstęgami:** zapowiedź 0,8 s (wstęgi sztywnieją i unoszą się), potem omiata krąg 4 m (12 obrażeń).
   - **Nowe skorupy:** co 20 s wyrastają dwie, idą do farmera i pękają w chmurę szronu.
   - Latarnia cały czas przyjmuje ×2.
   - **Wentyle reaktorów:** strzał w wentyl wyrzuca parę na 2 s. Jeśli Mimic jest w promieniu 4 m od tego reaktora, jest ogłuszony na 3 s i przyjmuje ×1,5.
   - Przy reaktorach jest ciepło, ale Mimic też się ich trzyma.
- **Nagroda:**
  - projekt **Cryo Rifle**,
  - Ark Alloy ×3,
  - strona Ark Log.

## Hjaltar, the Glacier Wyrm (boss, 4 fazy, Serce Lodowca)

Szkice: `peaks_stage3_3_hjaltar_*.png` (na lodzie, w locie, głowa przy wdechu), arena `peaks_stage3_5f_arena.png` i `5g_floes.png`.

Wąż z lodowego szkła (ok. 30 m, gruby na 3,8 m):
- **Ciało:** 14 lekko wypukłych członów. Grzbiet ciemnoniebieski w nakładających się łuskach ze szronem i grzebieniem kryształków, brzuch blady.
- **Rdzenie:** na bokach kryształowe narośla z błękitnym rdzeniem w środku, 28 rdzeni, to słabe punkty.
- **Kolce i błona:** po bokach rzędy kryształowych kolców z błoną. Na lodzie są złożone wzdłuż ciała, w locie rozłożone w długie falujące wstęgi.
- **Głowa:**
  - szeroki sierp (ok. 7 m) ze świecącą lodową krawędzią,
  - na końcach sierpa rzędy fioletowych oczu i dwa długie rogi odgięte do tyłu, na wierzchu kryształowe kolce,
  - paszcza pod sierpem: szeroka szpara z hakowatymi kłami i świecącym gardłem,
  - z brzegów sierpa zwisa kurtyna lodowych nitek.
- **Ogon:** wachlarz kryształowych płyt.
- Rzecz znajoma: faluje jak węgorz.

Życie 1500. Budzi się, gdy gracz wejdzie na płytę: lód trzeszczy, a pod płytą zaczyna krążyć cień.

1. **Faza 1, spod lodu.**
   - Pod płytą krąży cień ze świecącymi rdzeniami.
   - **Wyskok** pod graczem albo obok: zapowiedź 1,2 s (lód się wybrzusza, pierścień pęknięć, rośnie błękitny blask). Trafienie: 30 obrażeń i odrzut.
   - Przez 2,5 s leci łukiem i nurkuje gdzie indziej, a w płycie zostaje przerębel, który zamarza po 20 s.
   - W powietrzu rdzenie przyjmują ×2.
   - **Woda:** −20 ciepła/s, wyjście na brzeg przerębla trwa 1 s.
2. **Faza 2 (poniżej 75%), lodowe groby.**
   - Wypełza na płytę i pełznie w splotach.
   - **Oddech mrozu** w stożku: zapowiedź 1 s (krawędź sierpa jaśnieje). Zamyka w **lodowych grobach** ciepłe szczeliny (przestają grzać) i Lantern Moth, jeśli gracz ją ma (przestaje świecić i pomagać).
   - Farmer trafiony oddechem: 15 obrażeń i zamrożenie na 1 s (dash uwalnia).
   - Grób rozbijają 3 strzały albo rzucony Thermal Pepper (od razu).
   - **Uderzenie ogonem:** 20 obrażeń, do przeskoczenia.
   - Oczy na sierpie przyjmują ×2.
3. **Faza 3 (poniżej 50%), lot.**
   - Wzlatuje, a kolce z błoną rozkładają się w wstęgi. Krąży nad kotłem i **przelatuje z oddechem**.
   - Zapowiedź: na lodzie wzdłuż toru rośnie linia kryształków szronu (1,5 s). Trafienie: 25 obrażeń i −20 ciepła.
   - Chronią tylko seraki, a każdy przelot je kruszy: po 3 przelotach serak się rozpada. Osłon ubywa, więc trzeba się spieszyć.
   - Po każdym przelocie zawisa na skraju kotła i przez 2 s **robi wdech**: paszcza otwarta, wir wciąganego śniegu. Paszcza przyjmuje wtedy ×2,5.
   - 120 obrażeń w czasie wdechu strąca go na płytę: ogłuszenie na 4 s, ×1,5 wszędzie, a płyta pęka.
4. **Faza 4 (poniżej 25%), kry.**
   - Po upadku płyta rozpada się na **kry** na ciemnej wodzie. Kry kołyszą się i przechylają pod ciężarem, a 20–30 s po wejściu pękają i toną. Z brzegów odrywają się nowe.
   - Hjaltar płynie między krami (nad wodą widać grzbiet, kolce i rdzenie) i **gryzie kry**: zapowiedź 1 s (ciemny cień i bąble pod krą), potem kra pęka.
   - Gdy owinie się wokół kry, odsłania rdzenie grzbietu (×2).
   - **Cryo Rifle** pomaga: strzał w wodę robi małą krę na 8 s.
   - Pokonany tonie, a jezioro zamarza.
- **Nagroda:**
  - **Hjaltar's Tusk** (trofeum),
  - **Wyrm Core** ×2,
  - projekt **Cryo Pylon**,
  - latarnia ląduje na brzegu kotła,
  - (pytanie 5: co odblokowuje koniec Szczytów).

## Przedmioty i nagrody

Szkic: `peaks_stage3_4_items_*.png`.

| Co | Skąd | Co daje |
|---|---|---|
| **Ark Alloy** (surowiec) | Arka (6–8 na mapę), Mimic ×3 | Cryo Rifle, Cryo Pylon, później części z Arki |
| **Ark Log** (fabuła) | 3 strony w Arce, jedna od Mimika | wpisy w bazie danych. Tekst pisze autor, do tego czasu same znaki zapytania (jak przy robocie) |
| **Cryo Rifle** (projekt) | Mimic. Warsztat: 4 Frost Core + 3 Ark Alloy | **nowy slot na pasku** (jak rzucane nasiona), bez osobnego systemu broni. Strzał co 0,6 s, 8 obrażeń, zasięg 25 m, hałas jak z pistoletu. 3 trafienia w 4 s **zamrażają** na 2,5 s (zamrożony nie rusza się i przyjmuje ×1,5 z pistoletu). Stwory Szczytów potrzebują 5 trafień, a bossy tylko zwalniają (o 20% na 2 s). **Strzał w wodę** robi małą krę na 8 s (Hjaltar, potem też bagno) |
| **Wyrm Core** (surowiec) | Hjaltar ×2 | Cryo Pylon |
| **Cryo Pylon** (projekt) | Hjaltar. Warsztat: 1 Wyrm Core + 3 Ark Alloy + 2 Frost Core | budowla w bazie: kamienny cokół w szronie, trzy wygięte ramiona z blach Arki trzymają unoszące się grono Frost Core wokół jasnego rdzenia, wokół krążą lodowe pierścienie, u dołu mgła. W najeździe działa jak obrońca: zasięg 7 m, co 6 s zamraża do 3 szkodników na 3 s („frozen”) |
| **Hjaltar's Tusk** | boss | trofeum: jeden kieł z rogów sierpa wbity w kamień, u nasady w gnieździe tli się rdzeń |

## Wejście do etapu 3

Pokonanie Avalanche Matron już odblokowuje poziom III (`unlock_biome_level(&"peaks", 3)` w `peaks_stage2.gd`), a wybór poziomu na biom jest w grze od etapu 2. Brakuje samego poziomu: w `ExpeditionPrep._max_level()` Szczyty mają dziś najwyżej II, więc trzeba podnieść to do III (w buildzie debug poziom III zawsze, jak dziś II) i dopisać opis poziomu na ekranie wyprawy.

## Baza danych

Wpisy (Szczyty, poziom 3):
- stwory: Thawborer, Rimeweaver, The Mimic Crew (skorupa i prawdziwa postać), Hjaltar,
- miejsca: Arka w Lodowcu, Serce Lodowca,
- przedmioty: Ark Alloy, Ark Log (3 strony), Cryo Rifle, Wyrm Core, Cryo Pylon, Hjaltar's Tusk,
- zasady: trzeszczący lodowiec, serak, tunel, szronowa sieć.

Po trzy fakty jak dotąd, np.:
- przeczekać przejście Hjaltara we wnęce,
- znaleźć rdzeń skanerem,
- uniknąć echa strzału,
- rozbić lodowy grób,
- strącić Hjaltara przy wdechu,
- przejść po sieci Rimeweavera.

## Kolejność robienia (po akceptacji szkiców)

1. **Poziom 3 Szczytów:**
   - wariant generatora: szerszy lodowiec, pole seraków, linie przesunięć, tunele, okna czystego lodu, miejsce na Arkę, płyta w kotle,
   - poziom III na ekranie wyprawy,
   - testy (deterministyczne rozmieszczenie z ziarna mapy).
2. **Trzeszczący lodowiec:**
   - zapowiedź, świecące pęknięcia, otwieranie szczelin, nowe żyły Frost Core,
   - przewracające się seraki z cieniem,
   - **Rimeweaver** i szronowe sieci (most, przyklejanie, nić).
3. **Tunele:**
   - wytopione wejścia, wnętrze bez wiatru, wnęki, żyły,
   - **Thawborer** (pod lodem, wyskok, gorący otwór),
   - Hjaltar pod lodem (okna, przejście przez tunel).
4. **Arka:**
   - kadłub, wyrwa, korytarz, komory, sala reaktorów, mostek,
   - migające światła i mgła, ciepło reaktorów,
   - Ark Alloy, Ark Log (miejsca na tekst autora).
5. **The Mimic Crew i Cryo Rifle:**
   - skorupy, powtarzanie ruchów, skaner, przeskoki rdzenia,
   - prawdziwa postać (echo strzału, wstęgi, wentyle),
   - Cryo Rifle: slot, zamrażanie, kra na wodzie.
6. **Serce Lodowca:**
   - **Hjaltar** (cztery fazy): przeręble, lodowe groby, lot z oddechem i kruszeniem seraków, kry,
   - Wyrm Core, Cryo Pylon (obrońca w najeździe), Hjaltar's Tusk, latarnia,
   - wpisy w bazie danych, test całego etapu.

## Pytania do autora

1. **Nazwy:** Thawborer, Rimeweaver, The Mimic Crew, Frozen Ark, Ark Alloy, Ark Log, Cryo Rifle, Hjaltar, Wyrm Core, Cryo Pylon, Hjaltar's Tusk, Glacier Heart (Serce Lodowca). Zostają, czy zmienić?
2. **Arka, kolonia i roboty:**
   - Mimic udaje kolonistów w skafandrach, jak w notatce o potworach („zaginiona kolonia”). Pasuje?
   - Arka nie ma w wyglądzie nic wspólnego z zamarzniętym robotem, więc związek możesz dopisać później. Zostawić tak?
   - Dziennik Arki piszesz Ty. Do tego czasu wpisy mają same znaki zapytania.
   - Czy w komorach Arki ma coś być, np. zamrożone nasiona obcych roślin jako nowa uprawa? To decyzja fabularna, więc bez Ciebie komory zostają puste.
3. **Cryo Rifle:** proponuję nowy slot na pasku (jak rzucane nasiona), bez osobnego systemu broni. Dobrze tak?
4. **Faza 2 Hjaltara:** zamraża ciepłe szczeliny i Lantern Moth (dronów na wyprawie nie ma). Pasuje?
5. **Nagroda za Hjaltara:** trofeum i Cryo Pylon (obrońca w najeździe, który zamraża szkodniki). Co ma odblokować koniec Szczytów (kręgi, inne biomy), decydujesz Ty.
6. **Zasady z etapu 2:** zamiecie rzadziej, lawiny i cienki lód zostają. Dobrze tak?
7. **Hjaltar pod lodem przez całą wyprawę** (widać go w oknach, przechodzi przez tunele, nie prowadzi do areny i nie da się go zaatakować). Pasuje?
