# Szklana Pustynia: plan biomu

> **Wygląd od 2026-12-22:** obowiązuje [Styl_graficzny.md](Styl_graficzny.md). Szkic nastroju i paleta powstały wcześniej, w starym wyglądzie: układ mapy i zasady gry zostają, wygląd trzeba dopasować do kadrów wzorcowych i pokazać autorowi od nowa. Kraina dostaje jeden kolor rządzący i jeden akcent.

Notatka z 2026-12-19. **Plan zaakceptowany 2026-12-19 („Akceptuję, rób szkic”), szkic nastroju czeka na ocenę, w grze nic jeszcze nie ma.** Opiera się na [Biomy_etapy.md](Biomy_etapy.md) (sekcja 3), [Biomy_brainstorm.md](Biomy_brainstorm.md) (sekcja 3) i [Potwory_i_rosliny_brainstorm.md](Potwory_i_rosliny_brainstorm.md). Nazwy w grze po angielsku.

Szczegółowo rozpisany jest etap 1 „Morze Szklanych Wydm”. Etapy 2 i 3 są zarysowane, bo w Szczytach każdy etap dostawał własny plan dopiero po skończeniu poprzedniego.

## Stan na 2026-12-20

- Plan zaakceptowany, szkic nastroju gotowy i czeka na ocenę autora: [Szklana_Pustynia_szkic.md](Szklana_Pustynia_szkic.md).
- Następny krok po akceptacji: próba techniczna. Przed nią przeczytać [Shadery_dla_biomow.md](Shadery_dla_biomow.md), punkt 5.
- Ponowny render wybranych kadrów (PowerShell, w folderze projektu; nazwy kadrów są w nagłówku skryptu):

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b -noaudio -P tools/blender/glass_desert_sketch.py -- landing oasis
```

## Jak powstawały poprzednie poziomy i co z tego bierzemy

Kolejność była zawsze ta sama: szkic nastroju w Blenderze → mapa testowa w grze bez stworzeń → plan rozgrywki ze szkicami stworzeń → budowa w 6–7 krokach, każdy ze zrzutami i testem. Między etapami była akceptacja autora.

- **Las:** `SpawnDirector`, teren losowany przy każdej wyprawie, wioska z handlarzem. Handel przyda się nomadom.
- **Bagna:** „czytanie wody”. Tutaj tak samo czyta się piasek.
- **Szczyty:** `BiomeTerrain`, generator detali z ziarna, śliski lód (`Player.traction`), jedna mapa na trzy etapy. Tutaj też wystarczy jedna.
- **Plany innych biomów z dziś** (Jaskinie, Trawa, Kaniony, Wyspy) sprawdziłem pod kątem powtórek. Dlatego nie ma tu kolejnego kolosa do wspinania ani kryształów, które reagują na strzał.

Uwagi autora, które obowiązują od początku:
- nic nie prowadzi do bossa,
- stworzenia są obce, nie ziemskie, i nie wyglądają jak maszyny, a rośliny nie mają twarzy,
- każdy wróg ma mały czuły punkt ([Wrogowie_zasady.md](Wrogowie_zasady.md)),
- mapa ma co najmniej 300–400 m boku, dużo szczegółów i wszystko się rusza.

## Największa różnica: cień jest miejscem

Słońce w grze już wędruje po niebie, a doba trwa 10 minut. Wyprawa trwa kilka minut, więc cienie wyraźnie się w jej trakcie przesuwają. Dotąd to była ozdoba. Tutaj **cień decyduje, gdzie można stać**, więc gra musi wiedzieć to samo, co widzi gracz.

**Propozycja:** kilka razy na sekundę gra puszcza promień od farmera w stronę słońca. Zasłonięty promień to cień. To tanie, dokładne i działa też pod ruchomym stworem.

Długość cienia skały o wysokości 10 m, policzona z obecnego ruchu słońca:

| Pora | Wysokość słońca | Cień |
|---|---|---|
| 05:30 albo 18:30 | ok. 10° | ok. 60 m |
| 08:00 (start nowej gry) | ok. 42° | ok. 11 m |
| 12:00 | 68° | ok. 4 m |

| Ryzyko | Jak je ograniczamy |
|---|---|
| Widać cień, a gra mówi „słońce” | cień rzucają tylko rzeczy z kolizją; szkło i drobne rośliny go nie rzucają; chmury i ich cienie są tu wyłączone |
| Gracz wyłączył cienie w ustawieniach | na Pustyni cień słońca zostaje zawsze, a ikona na pasku pokazuje słońce albo cień |
| W południe brakuje cienia | generator stawia nawisy i łuki; na drodze do ważnych miejsc odcinek w słońcu ma najwyżej 45 m. Sprawdza to test ziaren |
| Szkło jest przezroczyste, czyli drogie | szkło jako nieprzezroczysty materiał z udawaną głębią, jak lód w Szczytach; prawdziwa przezroczystość tylko w kilku miejscach |
| Wszystko się błyszczy i męczy wzrok | błyski małe i rzadkie, jasność nieba ograniczona, drgające powietrze tylko w oddali |

Cel jak w Szczytach: co najmniej 60 kl./s na GTX 1050 w 1920 × 1080.

## Etap 1 „Morze Szklanych Wydm”

### Nastrój: „roztopiony miód”

- **Paleta (propozycja sprzed nowego stylu):** miodowe i różowe wydmy, grzbiety ze stopionego szkła z zielonkawym prześwitem, turkusowe cienie, morskie niebo z bladym horyzontem.
- **Kształty:** szkło jest tu miękkie i zaokrąglone, jak zastygłe krople. Ostre kryształy zostają Kanionom, a błękit Szczytom.
- **Wszystko się rusza:** piasek sypie się z grzbietów, kuleczki szkła toczą się z wiatrem, powietrze drga na horyzoncie, cienie wędrują.
- **Dźwięk:** wydmy dzwonią na wietrze i pod stopami. Gra daje zdarzenia, a nagrania robi autor. Każda informacja z dźwięku jest też widoczna.
- **Noc:** szkło oddaje ciepło i świeci od środka, coraz słabiej aż do świtu. Grzbiety wydm rysują się jak żarzące się linie.

### Główna zasada: od cienia do cienia

Pasek **Heat** 0–100, na starcie 0. W odróżnieniu od wychłodzenia w Szczytach zależy od pory dnia i od tego, gdzie dokładnie stoisz.

| Warunki | Zmiana na sekundę (na start) |
|---|---|
| słońce o świcie i zmierzchu | +0,3 |
| słońce rano i po południu | +1,0 |
| słońce w południe | +1,6 (od zera do pełna ok. minuty) |
| stoisz na gołym szkle w słońcu | ×1,5 |
| cień | −4 |
| woda | −15 |
| noc | −2 |

- **Od 65:** farmer wolniejszy (×0,9), brzegi obrazu falują.
- **Od 85:** dash odnawia się półtora raza dłużej.
- **Przy 100:** 1,5 Kondycji/s. Jest czas dobiec do cienia.
- **Water Flask:** trzy łyki, każdy −35. Dostaje się go przy lądowaniu, a napełnia w źródle i w kielichach **Dewcup**.

**Rytm:** rano długie skoki, w południe krótkie, wieczorem cała mapa stoi otworem. Nocą upału nie ma, ale budzi się inna fauna. Gracz sam wybiera, o jakiej porze lecieć.

### Czytanie piasku

| Co widać | Co to znaczy | Liczby na start |
|---|---|---|
| zbity piasek w drobne fale | pewny krok | ×1 |
| gładki, sypki stok po zawietrznej | zapadasz się pod górę, w dół zjeżdżasz | ×0,75 pod górę |
| szklana tafla na grzbiecie i stoku | ślizg: szybko, ale parzy | do 12 m/s w dół, upał ×1,5 |
| mleczna skorupa z pęknięciami | pęka z brzękiem i budzi stwory w promieniu 18 m | skorupa znika do końca wyprawy |
| ciemny, powoli kręcący się lej | ruchome piaski | ×0,4; wyjście: 3 dashe |

Zjazd po szklanej wydmie ma być frajdą samą w sobie i najszybszą drogą między cieniami.

### Mapa

400 × 400 m, wydmy do ok. 16 m. Układ losowany, obracany i odbijany z ziarna. Wydmy układają się w poprzek wiatru: od nawietrznej łagodne, po zawietrznej strome.

- **Lądowisko:** skalna płyta z nawisem, pod którym zawsze jest cień.
- **Wyspy cienia:** 25–35 skalnych grzybów, łuków i żeber rozsianych po mapie.
- **Great Fulgurite:** szklane drzewo z pioruna, ok. 55 m, rozgałęzione i puste w środku. Punkt orientacyjny na całą mapę. W środku spiralna rampa na górną gałąź, gdzie leży projekt Cooling Module.
- **Oaza Pierwszego Źródła:** mini-biom, co najmniej 120 m od lądowiska.
- **2–3 stada Shadebacków** na losowanych trasach.
- **Niecka Glimmerjawa:** arena o promieniu ok. 30 m z sześcioma skałami, bez drogowskazów.

Upadek boli jak w Szczytach (od 7 m). Od Przebudzenia 50 wiatr niesie pył: upał rośnie o połowę wolniej, ale widać mniej. Prawdziwe burze szkła czekają na etap 2. Przy 100 planeta się broni jak wszędzie.

### Oaza Pierwszego Źródła (mini-biom)

Zagłębienie z chłodną wodą, gęste i zielono-fioletowe. Zamiast palm rosną **Veilpalmy**: wygięte pnie z kilkoma wielkimi, prześwitującymi żaglami, które składają się na noc. Żagle mają kolizję, więc dają prawdziwy cień. Reżyser nic tu nie wypuszcza.

Przy wodzie obozuje troje **Dust Nomads**. Są obcy, nie ludzcy: wysokie postacie w warstwach tkaniny, pod kapturem trzy małe światła. Po pokonaniu mini-bossa handlują na tym samym panelu co Sporekinowie. Ich historię zostawiam autorowi.

### Rośliny i obiekty

| Nazwa | Wygląd | Rola |
|---|---|---|
| **Dewcup** | nisko osadzony kielich z grubych łusek, w środku woda | jeden łyk do Water Flask; stoi tylko w cieniu |
| **Sunlash** | łodyga z przezroczystym dyskiem-soczewką | tylko w dzień: skupia słońce w plamkę, która goni gracza 1,2 s, potem parzy (12). W cieniu jest bezbronna |
| **Cistern Cactus** | żebrowane, obce beczki zrośnięte w łańcuch, świecące szwy | wypełnienie i zasłony; nocą rozchyla żebra |
| **Stonepetal** | dwie grube łuski udające kamyk | skaner ją pokazuje; miąższ: 15 Kondycji i −20 upału |
| **Fulgurite** | rozgałęzione szklane rurki w piasku | źródło Glass Sand |
| łuki, skalne grzyby, kuleczki, skorupy szkła | z generatora | cień, skala, gęstość |

### Stworzenia

Reżyser ma zwykłe zasady (limit 12, poza kamerą, +2 Przebudzenia za zabicie). Sposób pojawienia się: **piasek zapada się w mały lej**, dzwoni i po 1,5 s wychodzi stwór. Liczby są na start, do strojenia.

| Stworzenie | Życie | Koszt | Plan ciała i ruch | Co robi | Jak sobie radzić | Czuły punkt |
|---|---|---|---|---|---|---|
| **Stinglass** (2–4) | 24 | 5 | szklany pierścień na pięciu igłach, szósta wygięta nad nim; biega, obracając się | prawie niewidoczny, zdradza go świetlna plamka na piasku; kłuje (12) | patrzeć na ziemię, nie na stwora; nocą świeci i widać go od razu | bursztynowa kropla u nasady igły |
| **Blowglass** (3) | 14 | 4 | unoszący się worek z wywiniętą rurką | wydmuchuje powolne szklane bańki, które pękają odłamkami (8) | przebić bańkę blisko niego, zranią jego | żarzący się koniec rurki |
| **Noonback** (1, elita) | 90 | 14 | wachlarz ciemnych płyt na trzech grubych nogach | w dzień wygrzewa się i jest powolny (szarża 18), nocą oddaje ciepło i jest dwa razy szybszy | walczyć w dzień albo omijać nocą | szew między płytami |
| **Lidmaw** (10–14 na mapę) | 30 | stałe | okrągłe wieko równo z piaskiem, pod nim spirala chwytnych listew | siedzi **w cieniu**, wieko drga; z 2,5 m wyskakuje (16) | sprawdzić cień, zanim się w niego wbiegnie | zawias wieka |
| **Shadeback** (stada po 3) | – | otoczenie | trzy wysokie nogi i szeroka, miękka kopuła, ok. 7 m | spokojny, idzie powoli i **niesie cień** o promieniu 4 m; strzał płoszy stado na minutę | iść pod nim przez otwarte wydmy | – |
| **Glassbead** | – | otoczenie | żywe kuleczki, toczą się z wiatrem stadkami | nieszkodliwe | – | – |

- Lidmaw nigdy nie siedzi w jedynym cieniu w okolicy ani na lądowisku.
- **Shadeback** to najważniejsze stworzenie etapu: ruchomy cień zmienia otwartą wydmę w drogę. Nie da się na niego wejść ani go zabić.

### Oasis Tyrant (mini-boss, opcjonalny)

Nie hipopotam: szeroki, ciężki dzwon z grubym fałdem wokół, ok. 4 m. Fałd wciąga wodę i puchnie, przez skórę widać jej poziom. Na szczycie ma wieniec sześciu oczu tuż nad taflą. Życie 360.

1. **Faza 1, fala.** Wciąga wodę (1,5 s, poziom stawu opada), potem wypuszcza falę: 14 i zmycie z brzegu w słońce. Falę można przeskoczyć albo stanąć za pniem.
2. **Faza 2 (poniżej 50%), susza.** Wypija całe źródło i robi się ogromny i powolny. Napięty zawór na boku jest odsłonięty (×2). Każde 60 obrażeń w zawór oddaje część wody, a on słabnie.

**Nagroda:** nasiona **Cactus Cistern** ×3 i handel z nomadami (Glass Sand za rzadkie nasiona).

### Glimmerjaw (boss, 3 fazy)

Nie rekin: ok. 9 m, wrzeciono ze stopionych szklanych płyt, które wkręca się w piasek. Na grzbiecie wysoki żagiel ze szkła, z przodu trzy rozwierane szczęki-ostrza. Jedna rzecz znajoma: żagiel tnie powierzchnię jak płetwa. Życie 800.

1. **Faza 1, polowanie.** Krąży pod piaskiem, widać żagiel. Skręca, przyspiesza (1 s) i wyskakuje łukiem (20). Zwabiony pod szklaną taflę uderza w nią od spodu i utyka na 3 s z otwartymi szczękami.
2. **Faza 2 (poniżej 65%), leje.** Robi do trzech lejów po 12 s i czeka na dnie. Wciąganego ratują 3 dashe. **Boomshroom** wrzucony do leja wyrzuca go na powierzchnię na 4 s.
3. **Faza 3 (poniżej 30%), rozbicie.** Rozpada się w krążącą burzę odłamków (6/s). Chroni zawietrzna strona skały, a wiatr co falę zmienia kierunek. Pomiędzy falami składa się na 4 s wokół jasnego rdzenia (×2).

Skały areny dają też cień, więc w południe walka jest trudniejsza, a nocą łatwiejsza o upał.

**Nagroda:** nasiona **Sunbead** ×4, **Glimmer Sail** (trofeum), odblokowanie etapu 2. Latarnia ląduje w niecce.

### Przedmioty

| Co | Skąd | Co daje |
|---|---|---|
| **Glass Sand** (surowiec) | Fulgurite, 10–14 na mapę, przytrzymane E; Blowglass 40% | Cooling Module, handel, później szklarnia i soczewki |
| **Cooling Module** | projekt na Great Fulgurite; warsztat: 5 Glass Sand + 2 Bog Iron | upał rośnie ×0,6 |
| **Cactus Cistern** (uprawa) | Oasis Tyrant | dojrzała co cykl podlewa uprawy w promieniu 3 m, sama wody nie potrzebuje |
| **Sunbead** (uprawa) | Glimmerjaw | nie wymaga podlewania, ale rośnie tylko bez sąsiada na polach obok, bo potrzebuje pełnego słońca |
| **Chilled Nectar** (danie) | 2 Sunbead | upał rośnie o połowę wolniej przez całą wyprawę |

Co czeka i dlaczego:
- **Solar Panel:** w bazie nie ma jeszcze energii (decyzja #11 w [ToDo.md](../ToDo.md)).
- **Sand Fly:** w opisie bez niego Cactus Cistern nie owocuje. Zapylaczy w bazie jeszcze nie ma, więc roślina działa bez niego.

## Etapy 2 i 3: zarys

Obie warstwy wchodzą na tę samą mapę, jak w Szczytach.

| | Etap 2 „Burza Tysiąca Głosów” | Etap 3 „Rozbłysk” |
|---|---|---|
| Zasada | burze szkła i miraże: **prawdziwe rzeczy rzucają cień, miraże nie** | kilka rozbłysków na dzień, przeżyć można tylko w cieniu |
| Mini-biom | Miasto pod Wydmą, Sand-Bound Sentinel | Zasypana Szklarnia, Gardener-9 |
| Boss | The Mirage King, 3 fazy | Duneshaker, 4 fazy |
| Nagrody | Sun Lens i Lens Flower, Distiller, Sand Skiff | Greenhouse Dome, Solar Lance, Mirage Projector |
| Co musi być gotowe już w etapie 1 | ta sama funkcja „czy to rzuca cień” | miejsca głębokiego cienia na całej mapie |

- Cień prowadzi przez wszystkie trzy etapy: najpierw chroni, potem mówi prawdę, na końcu ratuje życie.
- Wnętrza (miasto, szklarnia, brzuch czerwia) leżą osobno pod mapą, jak Arka.
- **Greenhouse Dome** jest w brainstormie na poziomie 2, a w opisie etapów na 3. Zostawiam go na 3, jako nagrodę za Szklarnię.
- Szklarnia ma dawać ziemskie rośliny, a farma miała być bez ziemskiej flory. To pytanie na plan etapu 3.

## Kolejność robienia

1. **Szkic nastroju** w Blenderze (`tools/blender/glass_desert_sketch.py`): widok z lądowiska, ta sama wydma rano, w południe i wieczorem, czytanie piasku, Great Fulgurite, Oaza, stado Shadebacków, noc, mapa z góry, GIF wędrujących cieni. → **akceptacja**
2. **Próba techniczna** na szarych bryłach: cień z promienia i cień na ekranie w jednym miejscu, pasek upału, zjazd po szkle, pomiar klatek. → **autor przechodzi się od cienia do cienia**
3. **Mapa testowa** w grze, tylko w buildzie debug: wydmy, szkło, wyspy cienia, Fulgurite, Oaza bez nomadów, noc, testy ziaren. Bez stworzeń. → **ocena w grze**
4. **Szkice stworzeń, nomadów i bossów** z GIF-ami ruchu i osobny plan `Szklana_Pustynia_etap1.md` z poprawionymi liczbami. → **akceptacja**
5. **Budowa etapu 1** w sześciu krokach, każdy z testem i zrzutami:
   1. upał w pełni: skutki, Water Flask, Dewcup, Stonepetal,
   2. reżyser, Stinglass, Blowglass, Shadeback,
   3. Noonback, Lidmaw, Sunlash, Glass Sand, Cooling Module,
   4. Oasis Tyrant, nomadzi i handel, Cactus Cistern w bazie,
   5. Glimmerjaw,
   6. Sunbead i Chilled Nectar, baza danych, test całego etapu.

**Gotowe, gdy:** na 200 ziarnach z lądowiska da się dojść do Fulgurite, Oazy i areny, a żaden odcinek w południowym słońcu nie jest dłuższy niż 45 m. Cały zestaw `tests/run_tests.ps1` przechodzi, a pomiar daje co najmniej 60 kl./s.

## Gdzie to wejdzie w kod

**Nowe pliki** (wzór: Szczyty):
- `scripts/fx/desert_terrain.gd`, `desert_details.gd`, `desert_props.gd`, `desert_landmarks.gd`, `desert_weather.gd`,
- `scripts/world/glass_gen.gd`,
- `scripts/expedition/desert_expedition.gd`, `heat.gd`, `sun_shade.gd`, `sand_crust.gd`, `quicksand.gd` i klasy stworzeń,
- `art/materials/desert_floor.gdshader`, `desert_glass.gdshader`, `desert_prop.gdshader`,
- `scenes/levels/expedition_desert.tscn`,
- `tests/test_desert`, `test_desert_seeds`, `_desert_shots`, `_desert_bench`.

`heat.gd` liczy pasek bez sceny, jak `Warmth`, żeby test mógł go sprawdzić.

**Zmiany we wspólnych plikach:**
- `scripts/main.gd`, `scripts/ui/expedition_prep.gd`, `scripts/autoload/game_state.gd`: cel „Glass Desert”,
- `scripts/fx/day_night.gd`: paleta pustyni, niebo bez chmur, dostęp do kierunku słońca,
- `scripts/autoload/display.gd`: wyjątek dla cienia słońca na Pustyni,
- `scripts/expedition/spawn_director.gd`: grupy pustyni, osobno na dzień i noc,
- `scripts/player/player.gd`: zjazd po szkle,
- `scripts/data/codex.gd`, `recipes.gd`, `meals.gd`, `plant_catalog.gd`, `trades.gd`: wpisy, przepisy, uprawy, handel.

Kierunek wiatru jest wspólny dla całej gry. Pustynia ustawia własny na starcie i oddaje domyślny przy wyjściu.

**Praca równoległa:** kilka innych planów biomów zmienia te same wspólne pliki. Kroki 1–2 używają tylko nowych plików. Krok 3 robi naraz tylko jeden biom.

## Pytania do autora

1. **Pasek upału:** opis etapu go zakłada, ale to drugi pasek po wychłodzeniu. Zostaje, skoro zależy od cienia i pory dnia? Propozycja: tak.
2. **Noc bez upału:** kto poleci nocą, ominie główną zasadę, ale trafi na szybsze stwory. Propozycja: tak, to jego wybór.
3. **Mini-biom:** Oaza Pierwszego Źródła czy Wąwóz Wiatrowych Harf? Propozycja: Oaza, bo woda jest częścią zasady.
4. **Dust Nomads:** troje handlarzy już w etapie 1? Propozycja: tak, bez fabuły, dopóki jej nie napiszesz.
5. **Roboty:** czy ma tu być ich ślad, np. robot zasypany po szyję, który daje cień? Fabuły nie wymyślam. Bez decyzji go nie będzie.
6. **Nazwy:** Stinglass, Blowglass, Noonback, Lidmaw, Shadeback, Sunlash, Dewcup, Sunbead, Great Fulgurite. Zostają na czas szkiców?
