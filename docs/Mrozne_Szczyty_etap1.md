# Mroźne Szczyty, etap 1 „Pierwszy Śnieg”: rozgrywka

Notatka z 2026-12-10. **Zaakceptowany 2026-12-10 („Akceptuję, do gry”) i zrobiony w grze tego samego dnia: wszystkie 6 kroków z „Kolejności robienia”** (kod: `scripts/expedition/peaks_expedition.gd` i klasy stworów/miejsc; modele: `tools/blender/peaks_models.py`; test: `tests/test_peaks.gd`; zrzuty z gry `peaks_ingame_9..16_*.png`). Różnice wobec planu: ze Steamtuska nie wypada jeszcze kawałek trawertynu (trofeum); Gale Piper zostawia Frost Core z szansą 25%; projekt Insulated Suit leży u nasady uniesionej dłoni robota (dłoń jest pionowa); Ice Pick w warsztacie kosztuje 4 Frost Core + 2 Bog Iron; wejście do kotła na razie budzi stado od razu (bez osobnej zapowiedzi). Wcześniej: stwory poza Steamtuskiem zaakceptowane z prośbą o więcej szczegółów (dodane); Steamtusk przerobiony po uwadze „wygląda jak fabryka” (bez kominów, para spod łusek) (szkice: `art/source/sketches/peaks_stage1_*.png` i `.gif`, skrypt `tools/blender/peaks_stage1_sketch.py`; makieta paska ciepła z gry: `peaks_ingame_9_cold_mock.png`, `tests/_peaks_shots.tscn -- only=9`). Rozwija [Biomy_etapy.md](Biomy_etapy.md) (Szczyty, etap 1), [Biomy_brainstorm.md](Biomy_brainstorm.md) (Szczyty, P1) i [Mrozne_Szczyty_szkic.md](Mrozne_Szczyty_szkic.md) (Szczyty testowe są już w grze). Schemat taki sam jak w [Bagna_Mgiel_etap1.md](Bagna_Mgiel_etap1.md). Nazwy w grze po angielsku.

Stwory według zasad wyglądu v2 z [Postacie_plan.md](Postacie_plan.md): obcy plan ciała, obcy ruch, obcy materiał, jedna rzecz znajoma, własny podpis świecenia. Robimy je po staremu, skryptami Blendera (decyzja autora z 2026-11-29), a na kontrakt postaci przejdą razem z resztą stworów.

## Krótko: jak się gra

1. **Lądowanie** w dolinie. Zasady jak wszędzie: plecak, Przebudzenie, ewakuacja z latarni. Mapa losowana przy każdej wyprawie (już działa).
2. **Główna zasada etapu: wychłodzenie.** Trzeci pasek, **Warmth**, spada na mrozie, szybciej nocą i w śnieżycy. Grzeją Heater Bloomy, Parujące Źródła i zjedzony Thermal Pepper. Rytm etapu: idź, ogrzej się, idź dalej.
3. **Góry same przysyłają przeciwników** (ten sam reżyser co w lesie i na bagnie). Zamiast kokonu i wynurzenia: **śnieg pęka**. Zaspa wybrzusza się, pęka w obłoku puchu z trzaskiem i po 1,5 s wychodzi stwór. Słychać to z kierunku.
4. **Co można robić:**
   - zbierać znajdźki (lepsze wyżej, na półkach i przy szlaku),
   - zejść do **szczelin lodowca** po **Frost Core** (żyły w ścianach szczelin),
   - wejść na **zamarzniętego robota**: na wyciągniętej dłoni leży projekt **Insulated Suit**,
   - ogrzać się w **Parujących Źródłach**, zebrać dzikie **Thermal Peppery** i pokonać **Steamtuska** (mini-boss, opcjonalny),
   - wejść szlakiem do kotła na szczycie i w śnieżycy pokonać **stado śnieżnych kocurów** z matką **Hoarfrost** (boss, odblokowuje etap 2).
5. **Koniec:** ewakuacja z latarni albo po pokonaniu bossa latarnia ląduje w kotle.

## Wychłodzenie (zasada etapu)

Makieta z gry: `peaks_ingame_9_cold_mock.png` (pasek pod Przebudzeniem, szron na brzegach ekranu).

- **Warmth 0–100**, na starcie 100. Pasek pojawia się tylko w Szczytach (i w kolejnych zimnych miejscach).
- **Spada:** 0,45/s na mrozie (od pełnego do zera ok. 3,5 min), nocą ×1,6, w śnieżycy na szczycie ×2,5 (tam ok. 1,5 min). Trafienia kocurów i podmuchy Gale Pipera zabierają ciepło od razu.
- **Rośnie:**
  - przy **Heater Bloomie** (promień 4 m): +6/s; stoją przy szlaku co kawałek i w dolinie (już są w grze),
  - w **Parujących Źródłach** (ciepła strefa wokół tarasów): +8/s,
  - przy **ciepłych szczelinach** w kotle na szczycie: +6/s (miejsce na oddech w walce z bossem),
  - po zjedzeniu **Thermal Peppera**: od razu +50, potem przez 90 s wychłodzenie o połowę wolniejsze.
- **Skutki:**
  - poniżej 35: farmer wolniejszy (×0,9), szron wchodzi na brzegi ekranu, oddech paruje mocniej,
  - poniżej 15: dash odnawia się półtora raza dłużej,
  - przy 0: odmrożenie, czyli Kondycja spada o 1,5/s. Nie zabija od razu: jest czas, żeby dobiec do ciepła.
- **Ochrona:** **Insulated Suit** (wychłodzenie ×0,6), danie **Ember Stew** (wychłodzenie o połowę wolniej przez całą wyprawę), Thermal Pepper.
- Czytelność: nad Heater Bloomem i źródłami unosi się ciepłe drganie powietrza i para, nocą świecą na pomarańczowo. Ciepło widać z daleka.

## Reżyser przeciwników

Ten sam co w lesie i na bagnie (punkty, zakup grupy, poza kamerą, limit 12, znikanie ponad 90 m, +2 Przebudzenia za zabicie). Sposób pojawienia się: **śnieg pęka** (tylko tam, gdzie leży gruby śnieg). Nigdy w ciepłej strefie źródeł ani na lądowisku przez pierwsze 20 s. Gale Piper woli półki nad graczem.

Szkice: `peaks_stage1_1a_creatures_*.png` (Shardskipper, Gale Piper), `peaks_stage1_1b_creatures_*.png` (Cagefrond, Driftroller, Puffmite), ruch: `peaks_stage1_6_shard.gif`, `peaks_stage1_6_piper.gif`.

Szczegóły dodane po akceptacji (2026-12-10):
- **Shardskipper:** świecąca żyłka w każdym kolcu (nocą rysuje kształt), opaski przyrostu, kołnierz u nasady z kępką drobnych kryształków, grudki śniegu w stawach, żyłki na błonie rdzenia, łuki powiek nad oczami, ciemne zrogowaciałe groty stóp.
- **Gale Piper:** otwory jak w piszczałce (przy wdechu świecą fioletem), sople pod ustnikami, ścięgna spinające rury, żyłki na płucu, kołnierz z wiszącymi czułkami, opaska z pięciu oczu na przodzie (wcześniej oczy chowały się między rurami), kolana, trzy palce i szczecinki szronu na szczudłach.
- **Cagefrond:** ząbkowane brzegi liści, świecący nerw środkowy (nocą widać pułapkę: uczciwie wobec gracza), kryształki szronu, ciemne korzenie, bulwa w błonie z żyłkami; zamknięta zrzuca grudy śniegu i rozrywa skorupę wokół; obok młoda rozeta.
- **Driftroller:** warstwy nawiniętego śniegu i brudne smugi (widać obrót), wbite kamyki, gałązki i bryłki lodu, szczelina na oczy, wały śniegu po bokach śladu i odpadające grudy; rozbity: żebra płetw, falbany ze świecącymi kropkami, świecący nerw grzbietowy, nitki trzymające worki gazu, rzęski pod spodem, haczyki na kotwiczkach, resztki śniegu.
- **Puffmite:** podszerstek i dłuższe włoski ze świecącymi końcami, rumieńce, pierścienie na słupkach oczu, osiem rzęsek wiosłujących w parze, na której się unosi.
- **Rimecat / Hoarfrost:** zamiast pasków (zbyt ziemskie) ciemniejsze siodło i jasne pęknięcia szronu na skórze, świecąca linia boczna (rząd kropek, nocą zdradza kocura w zamieci), płytki grzbietowe pod grzywą, świecące krawędzie igieł i mniejsze igły między nimi, świecące wąsy-nici, ciemne smugi pod oczami, żebra i żyłki organu ciepła przez brzuch, kryształki na stawach, trzy palce z pazurami, ogon w pierścieniach z kolcami, wachlarz z błoną. Matka: sopelkowa broda, połamane igły, szron na barkach, pancerz z kolcami.

| Stworzenie | Życie | Koszt | Plan ciała i ruch | Co robi | Jak sobie radzić |
|---|---|---|---|---|---|
| **Shardskipper** (stado 3–5) | 18 | 4 | kolczasty czworościan: cztery kryształowe kolce z przeświecającego rdzenia, stoi na trzech, czwarty w górę; koziołkuje z kolca na kolec, skacze z półki na półkę | podskakuje i uderza z rozpędu: 8 obrażeń i **odrzut** (przy krawędzi groźny, bo upadek boli) | strzał w rdzeń, dash w bok, nie walczyć na krawędzi |
| **Gale Piper** (1–2) | 40 | 7 | pęk rur jak organy na czterech rurach-szczudłach, błona-płuco między rurami | z daleka wciąga powietrze (błona się nadyma, rury świecą i gwiżdżą coraz wyżej, 1,2 s), potem dmucha mroźnym podmuchem w stożku 10 m: **odpycha o 7 m** i zabiera 12 ciepła, bez obrażeń | schować się za skałą, przerwać strzałem w nadętą błonę (×2 obrażeń, podmuch przepada) |
| **Driftroller** (1, elita) | 70 | 14 | lekki stwór-balon oblepiony śniegiem; śnieżna kula toczy się w dół zbocza i rośnie | wypuszczany na zboczu nad graczem, toczy się prosto w dół: 25 obrażeń i przewrócenie. Po uderzeniu w skałę albo drzewo śnieg pęka i stwór unosi się bezbronny, ucieka w górę | uskok w bok (toczy się tylko w dół), rozbity: łatwy cel (worki gazu ×2) |
| **Cagefrond** | – | stały | rozeta kryształowych liści pod śniegiem, widać tylko lśniące końce | nadepnięty zamyka się w klatkę na 3 s; w środku −6 ciepła/s. 12–18 na mapę, przy szlaku i przy znajdźkach | patrzeć pod nogi (lśniące końce), z klatki: 3 dashe albo strzał w świecącą bulwę w środku, żar (Thermal Pepper) od razu |
| **Puffmite** | – | otoczenie | puchata kulka z trojgiem oczu na słupkach, unosi się w parze nad basenami | nieszkodliwa, ucieka przed graczem; wpis w bazie danych | – |

- **Łup:** **Frost Core** (z Shardskipperów 40%, z Driftrollera zawsze). Kryształ z płatkiem świecącym w środku; służy do Insulated Suit, później do chłodni i broni mrożącej.
- Podpisy świecenia nocą: Shardskipper cyjanowy rdzeń i migający grot górnego kolca, Gale Piper fioletowe pierścienie na rurach (pulsują jak dźwięk), Driftroller rząd sześciu bursztynowych oczu, Cagefrond lśniące końce liści, Puffmite miętowe futerko.

## Miejsca

- **Parujące Źródła** (mini-biom): ciepła strefa (reżyser tu nie wypuszcza), Puffmites w parze, **3–5 dzikich krzaków Thermal Peppera** (E: zrywasz 1–2 strąki do plecaka). W największym, najniższym basenie śpi **Steamtusk**.
- **Szczeliny lodowca**: w ścianach szczelin świecą błękitne **żyły Frost Core**. Przytrzymujesz E przez 2 s i dostajesz 1–2 Frost Core (jak Bog Iron na bagnie), 6–10 żył na mapę. Do szczeliny schodzi się rampą na jej końcu, a wpadnięcie z boku boli (3,5 m, poniżej progu upadku, ale wyjście jest tylko rampą). Z lodowca toczą się Driftrollery.
- **Zamarznięty robot**: wejście po zaspie na bryłę lodu, potem kolano, płyta piersiowa z kratką wentylacji jak schody, bark i wyciągnięta prawa ręka aż do dłoni (ok. 28 m nad półką). Na dłoni leży projekt **Insulated Suit** i jest stamtąd najlepszy widok na szczyt. Upadek z ręki boli, więc to próba zręczności, nie spacer. Skan robota daje wpis w bazie danych z samymi znakami zapytania: fabułę robotów dopisze autor.
- **Kocioł na szczycie**: arena bossa w wiecznej śnieżycy. Na obrzeżu misy trzy **ciepłe szczeliny** (para z ziemi, pomarańczowa poświata): grzeją, a kocury omijają je w skoku.

## Steamtusk (mini-boss, Parujące Źródła)

Szkice: `peaks_stage1_2_steamtusk_*.png` (spokojny i przed szarżą), zbliżenie głowy `peaks_stage1_2b_steamtusk_close_*.png`, ruch `peaks_stage1_6_tusk.gif` (oddech: fala łusek od paszczy do ogona). Wersja 2 (pierwsza z kominami wyglądała jak fabryka).

Niski, szeroki garb pokryty **zachodzącymi na siebie łuskami z trawertynu**, jak szyszka. Łuski mają te same barwy co tarasy źródeł (kremowe, z pomarańczowymi i rdzawymi pierścieniami przyrostu, z białym obrzeżem jak brzegi basenów) i rosną razem ze stworem. Na łuskach kępki miętowych i pomarańczowych glonów ciepłolubnych, z dolnych brzegów kapie woda. **Spod łusek prześwituje żar i sączy się para**: w spoczynku tylko wąskie szpary i nitki pary, a gdy się szykuje, łuski się unoszą i cały grzbiet świeci pasami żaru. Sześć krępych nóg z naciekami trawertynu i łuską na kolanie, stopy z trzema tępymi pazurami. Z przodu promienista paszcza: warga, ciemne gardło z żarem i świecącym pierścieniem, wieniec ząbków, **para dużych dolnych kłów** i cztery mniejsze, pod wargą czułki z kroplami. Nad paszczą łuskowy okap, pod nim łuk czterech oczu, po bokach dwa małe. Krótki ogon z trzema kolcami. Ok. 3,7 m długości z kłami. Życie 360. Rzecz znajoma: szarżuje z kłami jak dzik. Puffmites lubią unosić się w parze nad jego grzbietem.

1. **Faza 1, szarże.** Budzi się, gdy gracz wejdzie do jego basenu albo strzeli. Przed szarżą łuski unoszą się falą od paszczy do ogona, spod nich bucha żar i para (1 s), potem szarża w linii przez tarasy: 20 obrażeń i odrzut. Po szarży stoi chwilę zdyszany z uniesionymi łuskami: świecące szpary to słaby punkt (×2).
2. **Faza 2 (poniżej 50%), wrzątek.** Zanurza się w basenie: woda wrze, a na tarasach biją **gejzery**. Przed każdym na wodzie rośnie krąg bąbli (1,2 s). Gejzer parzy (15), ale para po nim **grzeje**: ryzyko i nagroda w jednym. Wynurza się co kilka gejzerów; wtedy pod pancerzem świecą pęknięcia brzucha (×2).
- **Nagroda:** nasiona **Heater Bloom** ×3 i **Thermal Pepper** ×3 (nowe uprawy w bazie), do tego kawałek trawertynu (trofeum).

## Rimecat Pride (boss, 3 fazy, kocioł na szczycie)

Szkice: `peaks_stage1_3_rimecats_*.png`, ruch `peaks_stage1_6_cat.gif`. Muzyka bossa jest gotowa.

**Rimecat** (śnieżny kocur, ok. 2,2 m długości): czworonóg na nogach ze stawami i z przednią parą złożonych ramion z hakami, czyli sześć kończyn. Głowa zrośnięta z ciałem pod kostną przyłbicą, **czworo oczu w dwóch parach** (lodowy cyjan, pionowe źrenice), paszcza z trzech płatów otwierana promieniście. Na grzbiecie grzywa z kryształowych igieł szronu (nocą świeci), przez przeświecający brzuch świeci pomarańczowy **organ ciepła** (kocury kradną ciepło), ogon kończy się kryształowym wachlarzem. Rzecz znajoma: skrada się, przyczaja i skacze jak kot, a przed skokiem drga ogonem.
**Hoarfrost** (matka stada, ok. 3,6 m): to samo ciało, większe, z koroną pięciu grzebieni i wyższą grzywą.

1. **Faza 1, polowanie w zamieci.** Cztery Rimecaty (po 60 życia) krążą poza widocznością, w śnieżycy widać tylko pary oczu. Skacze zawsze ten, na którego gracz nie patrzy. Zapowiedź: oczy rozbłyskują, wachlarz ogona dzwoni, obłoczek śniegu (0,8 s). Trafienie: 14 obrażeń i 10 ciepła. Dash w bok, odwrócić się w porę. Kocury nie skaczą w ciepłe szczeliny. Po trzech pokonanych albo przepędzonych wchodzi matka.
2. **Faza 2, Hoarfrost** (550 życia). Jej wycie **zagęszcza śnieżycę** (przez 8 s widać ok. 10 m) i przywołuje ocalałe kocury, które zachodzą z boków. Szarżuje w linii (18), z bliska tnie hakami (22). Przed cięciem staje dęba i odsłania brzuch: strzał w organ ciepła ×2.
3. **Faza 3 (poniżej 35%), lodowy pancerz.** Obrasta płytami lodu: kule się odbijają, brzuch zakryty. Pancerz kruszy **żar**: rzucony Thermal Pepper albo zwabienie jej przez ciepłą szczelinę. Po rozbiciu pancerza znów jest wrażliwa, ale co ok. 20 s obrasta od nowa.
- **Nagroda:** projekt **Ice Pick** (wspinaczka po lodowych ścianach: lodospady, ściany seraków; przyda się w etapie 2), **Rimecat Pelt** ×2 (trofeum, później futro chroniące przed zimnem z P3), odblokowanie etapu 2, latarnia ląduje w kotle.

## Przedmioty i nagrody (P1)

Szkic: `peaks_stage1_4_items_*.png`.

| Co | Skąd | Co daje |
|---|---|---|
| **Frost Core** (surowiec) | Shardskippery, Driftroller, żyły w szczelinach | Insulated Suit, później chłodnia i broń mrożąca |
| **Thermal Pepper** | dzikie krzaki w źródłach; nasiona od Steamtuska | zjedzony z paska: +50 ciepła i 90 s wolniejsze wychłodzenie; rzucony z drugiej ręki (PPM): wybuch żaru r 3 m, łamie lodowy pancerz i klatki Cagefrond, kocury uciekają |
| **Insulated Suit** | projekt na dłoni robota, warsztat: 3 Frost Core + 2 Mycelium Fiber | wychłodzenie ×0,6 (wygląd na farmerze dopiero na nowym farmerze z planu postaci) |
| **Heater Bloom** (nasiona) | Steamtusk | uprawa w bazie, plon **Warm Bulb**; grządka obok trzyma ciepło |
| **Thermal Pepper** (nasiona) | Steamtusk | uprawa w bazie, **rośnie tylko obok Heater Blooma** (zagadka jak Mgielnik i woda ze źródła) |
| **Ember Stew** | kuchnia: 2× Warm Bulb | na wyprawie wychłodzenie o połowę wolniejsze |
| **Ice Pick** | boss | wspinaczka po lodzie (etap 2) |
| **Rimecat Pelt** | boss | trofeum, później futro (P3) |

## Wejście do Szczytów

Plan odblokowywania zrobi autor. Do tego czasu w buildzie debug Szczyty są zawsze otwarte („Frost Peaks” na ekranie wyprawy).

## Baza danych

Wpisy: Shardskipper, Gale Piper, Driftroller, Cagefrond, Puffmite, Steamtusk, Rimecat, Hoarfrost, Frost Core, Thermal Pepper, Heater Bloom, Insulated Suit, zamarznięty robot (fabuła od autora), wychłodzenie. Po trzy fakty jak dotąd (skan, zabicie, użycie, ogrzanie się, wejście na robota...).

## Kolejność robienia (po akceptacji szkiców)

1. **Wychłodzenie:** pasek Warmth, źródła ciepła (Heater Bloom, źródła, ciepłe szczeliny w kotle), skutki, szron na ekranie, dziki Thermal Pepper (zrywanie i jedzenie), testy.
2. **Reżyser Szczytów** (śnieg pęka) + Shardskipper + Gale Piper + Frost Core + wpisy w bazie danych.
3. **Cagefrond** + **Driftroller** + rzucany Thermal Pepper (żar).
4. **Szczeliny z żyłami Frost Core** + **wejście na robota** (kolizja do chodzenia jak korzenie olbrzymów na bagnie) + projekt i przepis Insulated Suit.
5. **Steamtusk** + Puffmite + nasiona Heater Bloom i Thermal Pepper, uprawy w bazie, Ember Stew.
6. **Rimecat Pride** (trzy fazy) + Ice Pick, Rimecat Pelt, odblokowanie etapu 2, latarnia w kotle, wpisy, test całego etapu.

## Pytania do autora

1. **Nazwy:** Shardskipper, Gale Piper, Cagefrond, Driftroller, Puffmite, Steamtusk, Rimecat i Hoarfrost (całość: Rimecat Pride). Zostają, czy zmienić?
2. **Wychłodzenie:** od pełnego paska do zera ok. 3,5 min na mrozie i ok. 1,5 min w śnieżycy. Dobre tempo?
3. **Steamtusk v2** (łuski z trawertynu, para i żar spod łusek, bez kominów): tak może zostać?
4. **Robot:** wejście aż na dłoń z projektem Insulated Suit, a wpis w bazie z samymi znakami zapytania. Pasuje, czy robot ma dawać coś innego?
5. **Nagroda za bossa:** Ice Pick (wspinaczka po lodzie w etapie 2), czy coś, co przyda się od razu w bazie?
