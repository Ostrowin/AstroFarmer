# Mroźne Szczyty, etap 2 „Zamieć i Lawina”: rozgrywka

Notatka z 2026-12-12. **Zaakceptowany 2026-12-12 („Akceptuję, do gry”, odpowiedzi na pytania: jak w propozycjach) i zrobiony w grze tego samego dnia: wszystkie 6 kroków z „Kolejności robienia”** (kod: `scripts/expedition/peaks_stage2.gd` i klasy etapu; modele: `tools/blender/peaks_models2.py`; test: `tests/test_peaks2.gd`; zrzuty z gry `peaks_ingame_20..26_*.png`, `tests/_peaks2_shots.tscn`). Różnice wobec planu: lodowa hala stoi nad kotłem na szczycie (kopuła z wylotem od strony szlaku, rampa ze szlaku prowadzi do środka); Echoveil powtarza kroki, strzał i dzwonek kryształu; stoki lawinowe wybiera generator (bez urwisk: spadek najwyżej 0,85 m na metr); zwały lawin spowalniają, ale nie zamykają szlaku. Szkice: `art/source/sketches/peaks_stage2_*.png`, skrypt `tools/blender/peaks_stage2_sketch.py`. Rozwija [Biomy_etapy.md](Biomy_etapy.md) (Szczyty, etap 2) i [Mrozne_Szczyty_etap1.md](Mrozne_Szczyty_etap1.md) (etap 1 jest w grze). Nazwy w grze po angielsku.

Stwory według zasad wyglądu v2 z [Postacie_plan.md](Postacie_plan.md): obcy plan ciała, obcy ruch, obcy materiał, jedna rzecz znajoma, własny podpis świecenia. Robimy je jak w etapie 1, skryptami Blendera.

## Krótko: jak się gra

1. **Ta sama góra, ale wyżej i groźniej.** Mapa losowana jak w etapie 1, z tymi samymi miejscami (Parujące Źródła, szczeliny, zamarznięty robot). Dochodzą stoki lawinowe, cienki lód nad szczelinami, lodospady i mini-biom **Dolina Kryształowych Golemów**. Kocioł na szczycie zamienia się w **lodową halę Matrony**.
2. **Wychłodzenie zostaje** (pasek Warmth z etapu 1). Dochodzą trzy nowe zasady:
   - **Zamiecie**, które przychodzą nagle,
   - **lawiny od hałasu**, także od twoich strzałów,
   - **cienki lód** nad szczelinami.
3. **Reżyser:** stwory z etapu 1 i dwa nowe, **Frostskater** (na lodzie) i **Echoveil** (tylko w zamieci). Pojawiają się tak samo jak dotąd: śnieg pęka.
4. **Co można robić:**
   - wspinać się z **Ice Pickiem** (nagroda z etapu 1) po lodospadach na półki ze znajdźkami i na skróty,
   - zejść w Dolinę i pokonać **Prism Wardena** (mini-boss, opcjonalny),
   - zbierać **Songglass Shard** w Dolinie,
   - wejść do lodowej hali i pokonać **Avalanche Matron** (boss, odblokowuje etap 3).
5. **Koniec:** ewakuacja z latarni albo po pokonaniu bossa latarnia ląduje przed wylotem hali.

## Zasady etapu

### Zamieć (whiteout)

- Przychodzi na całą mapę co 3–5 min i trwa 40–60 s. Widać wtedy ok. 15 m, a wychłodzenie jest ×2 (łączy się z nocą).
- **Zapowiedź (5 s):** wiatr się wzmaga, po brzegach ekranu biegną smugi śniegu, Heater Bloomy przygasają. Zapowiedź jest krótka, więc zamieć nadal zaskakuje, ale gracz ma czas skręcić do ciepła.
- **Przez zamieć widać:** latarnię lądowania, Heater Bloomy, źródła i ciepłe szczeliny. Świecą przez biel, więc da się dojść do ciepła albo do ewakuacji. Do bossa nic nie prowadzi.
- Tylko w zamieci przychodzą **Echoveile**. Gdy zamieć mija, rozpadają się w śnieg.
- Do **Doliny** zamieć nie wchodzi: w środku nadal widać daleko i jest ciepło.

### Lawiny od hałasu (szkic: `peaks_stage2_5a_slope.png`)

- Na mapie są 3–5 **stoków lawinowych**: zbocze pod nawisem na grani, na stoku skały, u dołu zwykle szlak albo szczelina.
- Każdy stok ma **napięcie śniegu** 0–100, które z czasem opada (−3/s):

  | Źródło hałasu | Napięcie |
  |---|---|
  | strzał w promieniu 25 m | +6 |
  | trafienie prosto w nawis | +40 |
  | wybuch (żar Thermal Peppera, uderzenie Driftrollera) | +25 |
  | podmuch Gale Pipera | +15 |

- **Czytelność:** pod nawisem jest pęknięcie. Przy 50 robi się dłuższe, przy 75 sypie się z niego śnieg. Przy 100 nawis się odrywa (1,5 s dudnienia i obłok pyłu), a fala schodzi w dół stoku pasem szerokim na 14–20 m (ok. 14 m/s, ok. 3 s).
- **Trafienie falą:** 30 obrażeń i **zasypanie**. Wychodzisz 3 dashami (jak z klatki Cagefronda), a w tym czasie tracisz 6 ciepła/s.
- **Osłona:** stojąc tuż za skałą (od strony dołu), jesteś bezpieczny.
- Fala trafia też stwory: małe ginie, duże ogłusza. Można więc **celowo zwabić stado pod stok i strzelić w nawis**.
- Po lawinie na stoku zostają **zwały** do końca wyprawy. Spowalniają ruch i zasłaniają przejścia, więc szlak trzeba obejść. Na części map stare zwały leżą już od lądowania, i stąd biorą się szlaki zmieniające się z wyprawy na wyprawę.

### Cienki lód

- Szczeliny lodowca z etapu 1 są miejscami przykryte **cienkim lodem**. Jest ciemniejszy od śniegu, ma widoczne pęknięcia, a przy nadepnięciu trzeszczy i bieleje.
- Pęka 1,5 s po wejściu. Wtedy wpadasz do szczeliny (3,5 m, mało obrażeń, wyjście rampą jak w etapie 1). Przebiec się da, zatrzymać się nie.
- Frostskatery są lekkie i nie wpadają, za to celowo kruszą lód wokół gracza. Echoveile wabią na cienki lód.

### Lodospady i Ice Pick

- Na ścianach skalnych są 3–5 **lodospadów**. Z Ice Pickiem: podchodzisz, trzymasz kierunek na ścianę i się wspinasz (2,5 m/s). W czasie wspinaczki wychłodzenie jest ×2 i nie można strzelać, a puścić się można w każdej chwili.
- Na górze są półki ze znajdźkami i skróty, m.in. do Doliny. Bez Ice Picka do Doliny prowadzi tylko dłuższa droga.

## Reżyser przeciwników

Ten sam co w etapie 1 (śnieg pęka, poza kamerą, znikanie ponad 90 m, +2 Przebudzenia za zabicie). Budżet punktów o 30% większy, limit 14. Nigdy w Dolinie ani na lądowisku przez pierwsze 20 s. Z etapu 1 zostają Shardskipper, Gale Piper, Driftroller (częściej na stokach lawinowych), Cagefrond i Puffmite (w Dolinie też, lubią ciepło).

Szkic: `peaks_stage2_1_creatures_*.png`.

| Stworzenie | Życie | Koszt | Plan ciała i ruch | Co robi | Jak sobie radzić |
|---|---|---|---|---|---|
| **Frostskater** (2–3) | 30 | 6 | trójnóg-ślizgacz (ok. 3 m): pancerz z trzech płatów w plamach szronu, na grzbiecie żagiel z przeświecającej błony na kryształowych drzewcach (łapie wiatr), trzy pary oczu na słupkach, trzy wysokie nogi z kolcami w stawach i długimi kryształowymi płozami | na lodzie (lodowiec, cienki lód, zamarznięte baseny) żegluje pętlami z wiatrem (12 m/s) i w przelocie tnie płozą: 12 obrażeń i lekki odrzut. Celowo kruszy cienki lód wokół gracza. Na śniegu brnie niezdarnie (3 m/s) | zejść z lodu na śnieg; strzał w żagiel go rozdziera, Frostskater przestaje żeglować i obrywa ×1,5; dash w poprzek jego toru |
| **Echoveil** (1–2, tylko w zamieci) | 45 | 9 | wirnik z zamieci (ok. 3,5 m): trzy wygięte skrzydła z błony z lodowym żebrem, żyłkami i oczkiem na końcu, piasta ze spiralnym „uchem” i świecącym jądrem, z tyłu wąsy, z dołu szerokie wstęgi; unosi się i wiruje | trzyma się na granicy widoczności i **powtarza dźwięki, które gra już ma** (kroki farmera, strzał, pisk Puffmite), przesunięte i z pogłosem, żeby zwabić gracza na cienki lód albo pod nawis. Potem zachodzi od tyłu i **owija**: skrzydła zamykają się wokół gracza, ekran bieleje (2,5 s), −8 ciepła/s | uwolnić się 2 dashami albo strzałem w jądro. Słaby punkt: po każdym powtórzonym dźwięku przez 1,5 s „nasłuchuje” (skrzydła rozłożone, ucho świeci), wtedy jądro ×2. Trafiony ucieka w zamieć |

- **Łup:** Frost Core (Frostskater 30%, Echoveil 50%).
- **Podpisy świecenia nocą:**
  - Frostskater: lodowe ostrza płóz, fioletowe oczy i żyłki żagla,
  - Echoveil: fioletowe żyłki skrzydeł, oczka na końcach i jądro (w zamieci widać tylko te kropki),
  - młode Matrony: bursztynowe oczy.

## Miejsca

- **Stoki lawinowe** (3–5) i **lodospady** (3–5), opisane wyżej. Na szkicu stoku są razem: nawis, pęknięcie, schodząca lawina, skały-osłony, stare zwały, ściana z lodospadem i farmer na czekanie, a u dołu cienki lód z Frostskaterami.
- **Szczeliny** z etapu 1, teraz z cienkim lodem. Żyły Frost Core zostają.
- **Dolina Kryształowych Golemów (Crystalsong Hollow)**, mini-biom (szkic `peaks_stage2_5b_hollow*.png`). Jedna na mapę, kotlinka ok. 32 m średnicy:
  - nie pada w niej śnieg i jest ciepło (+4 ciepła/s), zamieć do środka nie wchodzi, reżyser tu nie wypuszcza,
  - ziemia pokryta różowo-złotą kryształową trawą i kamykami, w powietrzu unoszą się złote drobiny,
  - 11 drzew **Songglass**: skręcone pnie z kryształowych słupów, gałęzie z odłamkami, korony zwisających kryształowych dzwonków. Na wietrze kołyszą się i dźwięczą (dzwonki rozbłyskują),
  - **krąg siedmiu śpiących golemów** wyznacza arenę, w środku czeka Prism Warden,
  - na krawędzi kryształowe skały, a za nimi zaczyna się śnieg i zamieć. Ciepła, śpiewna cisza w środku zamieci,
  - **Songglass Shard** (nowy surowiec): E przy odłamkach u stóp drzew, 4–6 na Dolinę.
- **Lodowa hala Matrony** (arena bossa, szkic `peaks_stage2_5c_cave.png`):
  - lodowa kopuła u czoła lodowca z szerokim jasnym wylotem, przez który się wchodzi,
  - pod sklepieniem setki sopli, na podłodze zaspy,
  - sześć **skalnych filarów** jak klepsydry, cztery z nich między wylotem a areną (osłona przed lawiną),
  - w hali nie ma wiatru, więc wychłodzenie jest zwykłe (×1); przy dwóch filarach są ciepłe szczeliny jak w kotle z etapu 1.

## Prism Warden (mini-boss, Dolina)

Szkic: `peaks_stage2_2_warden_*.png` (zwykły, dźwięczący, śpiący golem z kręgu, drzewo Songglass).

Geoda na czterech wysokich kryształowych słupach (ok. 4,5 m):
- szaro-fioletowa skorupa w warstwach z kryształowym nalotem, rozłupana szczeliną przez grzbiet i przód,
- ze szczeliny wyrasta gąszcz różowo-złotych kryształów ze świecącymi rdzeniami, na grzbiecie korona pięciu dużych pryzmatów,
- z przodu pozioma szpara ze złotym światłem: to oko,
- stopy z kamiennych brył,
- rzecz znajoma: tupie i przestępuje z nogi na nogę jak ciężki słoń.

Życie 420. Budzi się, gdy gracz wejdzie w krąg golemów albo strzeli w golema.

- **Zasada walki: kule się odbijają.** Pocisk odbija się od kryształu jasną różowo-złotą smugą i wraca w stronę gracza z połową obrażeń. Warden jest wrażliwy (×1,5) tylko, kiedy **dźwięczy**: widać wtedy wokół niego pierścienie rezonansu, kryształy jaśnieją, a w powietrzu drga pył. Dźwięczy:
  - 2,5 s po własnym uderzeniu w ziemię,
  - 2 s po tym, jak gracz strzeli w drzewo Songglass w promieniu 8 m od niego.

  Opłaca się więc zwabić go pod drzewo i strzelić w drzewo.
- **Ataki:**
  - **Promień z korony:** pryzmaty jaśnieją przez 1 s, potem promień omiata arenę (15 obrażeń).
  - **Tupnięcie:** wyskok na słupach i uderzenie, fala w kręgu (18 obrażeń, przeskoczyć albo dash). Po tupnięciu dźwięczy.
  - **Odłamki:** salwa kryształów łukiem ze szczeliny (8 obrażeń za każdy).
- **Faza 2 (poniżej 50%):** korona rozszczepia promień na trzy, a promienie **kruszą drzewa Songglass**. Źródeł rezonansu ubywa, więc trzeba się spieszyć albo częściej wywoływać tupnięcia.
- **Nagroda:**
  - projekt **Resonance Harp**,
  - nasiona **Snowglass Lily** ×3,
  - Songglass Shard ×3.

## Avalanche Matron (boss, 3 fazy, lodowa hala)

Szkice: `peaks_stage2_3_matron_*.png` (spokojna z młodymi, ryk, rzut głazem), arena `peaks_stage2_5c_cave.png`.

Niski, szeroki sześcionóg (ok. 8 m długości):
- **Skóra:** łupkowoniebieska w smugach szronu, ciemniejszy grzbiet, na bokach dwa rzędy płyt, jaśniejszy brzuch z rzędami turkusowych porów, z boków zwisają igły szronu.
- **Grzbiet:** czapa ubitego śniegu z soplami na krawędzi, a w niej głazy i bryły lodu w koszu z sękatych wici z turkusowymi końcami.
- **Głowa:** z przodu wielka kostna **tarcza-pług**, wachlarzowata jak muszla przegrzebka, wklęsła jak lemiesz, z żebrami i wyszczerbioną górną krawędzią w lodowych szpikulcach. W dolnych rogach tarczy dwa kły ryjące śnieg, u jej dołu **nieregularne gniazda bursztynowych oczu**.
- **Paszcza i miech:** pod tarczą pozioma paszcza z grzebieniem lodowych zębów, pod szczęką przeświecający **worek-miech** z turkusowymi żyłkami.
- **Nogi:** trzyczłonowe z płytami i kolcami szronu na łokciach, stopy jak wachlarze palców spiętych błoną (rakiety śnieżne).
- Rzecz znajoma: ryje i pcha śnieg jak pług.

Życie 1100. Młode (**Avalanche pup**, ok. 1,5 m) to jej małe kopie z tarczką i sześcioma krótkimi nóżkami.

1. **Faza 1, głazy z grzbietu.** Trzyma się w głębi hali. Wić wyrywa z czapy głaz albo bryłę lodu i rzuca łukiem przez grzbiet (cień rośnie na ziemi, lot 1,2 s):
   - głaz: 20 obrażeń, rozpada się na 3 toczące się bryły,
   - bryła lodu: pęka w kręgu (12 obrażeń).

   Gdy gracz podejdzie blisko, Matrona szarżuje i pcha przed sobą wał śniegu (25 obrażeń). **Strzał w głaz uniesiony w wici** strąca go Matronie na grzbiet: 60 obrażeń i 2 s ogłuszenia. Gniazda oczu cały czas ×2.
2. **Faza 2 (poniżej 65%), ryk.**
   - Przez 2,5 s nadyma miech: worek rośnie, a turkusowe żyłki świecą coraz mocniej.
   - Potem ryczy, a 3 s później **przez wylot wpada lawina** i przechodzi przez całą halę. Przetrwasz tylko za filarem (od strony areny).
   - Fala zasypuje jak na stokach i zostawia nowe zaspy, więc podłoga hali zmienia się po każdym ryku.
   - **Nadęty miech to słaby punkt (×2,5):** 100 obrażeń w miech przerywa ryk (lawiny nie ma), a Matrona jest ogłuszona na 3 s.
3. **Faza 3 (poniżej 30%), szał z młodymi.**
   - Ze śniegu wychodzą 3–4 młode (po 25 życia). Szarżują w linii z tarczką, pchając śnieg: 8 obrażeń i odrzut. Z przodu tarczka przyjmuje połowę obrażeń, z tyłu dostają ×1,5.
   - Co ok. 6 s Matrona uderza przednimi nogami w ziemię i strąca 3–5 sopli ze sklepienia. **Zapowiedź:** na ziemi rośnie ciemny cień z lodową obwódką (1,2 s). Sopel zadaje 25 obrażeń, młodemu też.
   - Strącone sople leżą jeszcze chwilę jako przeszkody i osłona.
- **Nagroda:**
  - **Matron Crest** (trofeum),
  - odblokowanie etapu 3,
  - latarnia ląduje przed wylotem hali,
  - (pytanie 5: czy coś użytecznego do bazy?).

## Przedmioty i nagrody

Szkic: `peaks_stage2_4_items_*.png`.

| Co | Skąd | Co daje |
|---|---|---|
| **Songglass Shard** (surowiec) | odłamki w Dolinie, Prism Warden | Resonance Harp, później ozdoby i kryształowe narzędzia |
| **Resonance Harp** (projekt) | Prism Warden. Warsztat: 3 Songglass Shard + 2 Frost Core | budowla w bazie: kamienny cokół w kryształowym nalocie, dwa kryształowe ramiona jak lira, siedem świecących strun. W najeździe działa jak obrońca: zasięg 8 m, przegania do 4 szkodników („lulled”), czyli najwięcej ze wszystkich obrońców |
| **Snowglass Lily** (nasiona) | Prism Warden | uprawa w bazie. **Rośnie tylko z dala od Heater Blooma** (lustrzana zagadka do Thermal Peppera, który rośnie tylko obok niego). Plon: **Snowglass Petal** |
| **Clearsight Tea** | kuchnia: 2× Snowglass Petal | na wyprawie w zamieci widać o 10 m dalej |
| **Ice Pick** | etap 1 | wspinaczka po lodospadach |
| **Matron Crest** | boss | trofeum: odłamany wachlarz tarczy w bryle lodu na kamieniu, w gnieździe oka słaby żar |

## Wejście do etapu 2

Etap odblokowuje pokonanie Rimecat Pride (w grze już jest: `unlock_biome_level(&"peaks", 2)`). Brakuje wyboru poziomu dla Szczytów na ekranie wyprawy: dziś poziom liczy się od Łąki (`GameState.max_level()`), a dla innych biomów jest zawsze 1. Trzeba poziomu na biom. Jak odblokować same Szczyty, zdecyduje autor (bez zmian od etapu 1).

## Baza danych

Wpisy (Szczyty, poziom 2): Frostskater, Echoveil, Prism Warden, golem z kręgu, drzewo Songglass, Avalanche Matron, Avalanche pup, Songglass Shard, Resonance Harp, Snowglass Lily, Clearsight Tea, zamieć, lawina, cienki lód. Po trzy fakty jak dotąd, np.:
- przeżyć lawinę za skałą,
- przerwać ryk,
- wywołać rezonans strzałem w drzewo,
- uwolnić się z objęć Echoveila.

## Kolejność robienia (po akceptacji szkiców)

1. **Poziom 2 Szczytów:**
   - wybór poziomu na biom na ekranie wyprawy,
   - wariant generatora (Dolina, stoki, lodospady i hala zamiast kotła),
   - testy (deterministyczne rozmieszczenie z ziarna mapy).
2. **Zamiecie:**
   - zapowiedź, widoczność, wychłodzenie ×2,
   - światła widoczne przez zamieć,
   - **Echoveil** z powtarzaniem dźwięków, owinięciem i nasłuchiwaniem.
3. **Lawiny:**
   - nawisy, napięcie śniegu, fala, zasypanie,
   - osłona za skałą,
   - zwały zostające do końca wyprawy, stare zwały od lądowania,
   - trafianie stworów.
4. **Ruch po lodzie:**
   - cienki lód,
   - **Frostskater**,
   - lodospady i wspinaczka z Ice Pickiem.
5. **Dolina:**
   - kryształowa trawa, drzewa Songglass, krąg golemów,
   - **Prism Warden** (odbijanie kul, rezonans, dwie fazy),
   - Songglass Shard,
   - Resonance Harp (obrońca w najeździe),
   - Snowglass Lily (uprawa z warunkiem „z dala od”), Clearsight Tea.
6. **Lodowa hala:**
   - **Avalanche Matron** (trzy fazy) i młode,
   - sople z cieniem,
   - Matron Crest, odblokowanie etapu 3, latarnia,
   - wpisy w bazie danych, test całego etapu.

## Pytania do autora

1. **Nazwy:** Frostskater, Echoveil, Prism Warden, Songglass (drzewo i Shard), Avalanche Matron (i Avalanche pup), Resonance Harp, Snowglass Lily, Snowglass Petal, Clearsight Tea. Zostają, czy zmienić?
2. **Mapa etapu 2:** proponuję ten sam generator z nowymi miejscami (Źródła i robot zostają, dochodzi Dolina, kocioł zamienia się w halę Matrony). Czy wolisz osobną, wyższą mapę?
3. **Zamiecie:** w notatce „bez ostrzeżenia”, a proponuję 5 s zapowiedzi (wiatr, smugi śniegu na brzegach ekranu). Zostaje zapowiedź?
4. **Lawiny od własnych strzałów,** z możliwością wywołania ich celowo na stwory: dobrze tak?
5. **Nagroda za Matronę:** Crest (trofeum) i etap 3. Czy ma dawać też coś użytecznego w bazie albo na wyprawie?
6. **Echoveil** powtarza dźwięki, które gra już ma (kroki, strzał, Puffmite). Pasuje?
