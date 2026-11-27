# Bagna Mgieł, etap 1 „Kraina Pijawek”: rozgrywka

Notatka z 2026-11-21. Plan zaakceptowany 2026-11-21 (pytania z końca przyjęte z propozycjami) (szkice: `art/source/sketches/marsh_stage1_*.png`, skrypt `tools/blender/marsh_stage1_sketch.py`). Rozwija [Biomy_etapy.md](Biomy_etapy.md) (Bagna, etap 1), [Biomy_brainstorm.md](Biomy_brainstorm.md) (Rice Paddy, Bog Iron) i [Bagna_Mgiel_szkic.md](Bagna_Mgiel_szkic.md) (wygląd; bagno jest już w grze w wersji testowej, mapa 400×400 m). Schemat taki sam jak w [Grzybowy_Las_etap1.md](Grzybowy_Las_etap1.md). Nazwy w grze po angielsku.

## Krótko: jak się gra

1. **Lądowanie** na suchej kępie. Zasady jak wszędzie: plecak, Przebudzenie, ewakuacja z latarni. Mapa losowana przy każdej wyprawie (kanały, stawy, kurhan, arena, przystań).
2. **Główna zasada etapu: czytanie wody.** Woda ma trzy stopnie, które już działają w grze: kępa (pełna prędkość), płycizna (×0,7), głębia po pierś (×0,45). Etap 1 dokłada do płycizny **pijawki**: tam, gdzie trzcina i lilie, jest płytko i bezpiecznie od Bogmawów, ale pijawki czekają w gęstwinie.
3. **Bagno samo przysyła przeciwników** (ten sam reżyser co w lesie, poza polem widzenia). Zamiast kokonu z grzybni: **z wody** wychodzą bąble, rozchodzi się krąg, plusk i stworzenie wynurza się po 1,5 s. Słychać to z kierunku.
4. **Co można robić:**
   - zbierać znajdźki bagna (część leży w płyciźnie, nocą więcej),
   - nurkować wzrokiem w **Głębiny**: tęczowy kożuch na wodzie zdradza **Bog Iron** na dnie,
   - wspinać się po **olbrzymich drzewach** (korzenie jak mosty nad wodą, gałęzie jak ścieżki; w dziupli projekt Waders; szkic w [Bagna_Mgiel_szkic.md](Bagna_Mgiel_szkic.md)),
   - wejść na **Kościany Kurhan** i pokonać **Bonepickera** (mini-boss, opcjonalny),
   - pójść śladami wleczenia do areny i pokonać **Bogmaw Eldera** (boss, odblokowuje etap 2).
5. **Koniec:** ewakuacja z latarni albo po pokonaniu bossa latarnia ląduje przy arenie.

## Pijawki (zasada etapu)

Szkic: `marsh_stage1_1b_leeches.png`, `marsh_stage1_6_deep_pool.png`.

- **Leech Bed:** płaty płycizny (zawsze przy trzcinie, liliach albo w stawach przy brzegu), 15–20 na mapę. W wodzie widać ciemne, wijące się kształty i delikatne **kilwatery w kształcie V**, które płyną w stronę gracza. Duże pijawki (0,4–0,8 m), żeby było je widać z daleka.
- **Przyssanie:** pijawka, która dopłynie, przysysa się do nogi (widać ją na modelu farmera). Najwyżej **5 naraz**, każda zabiera **0,6 Kondycji/s**.
- **Jak się pozbyć:**
  - wyjść na suchą kępę: po **3 s** na suchym wszystkie odpadają,
  - **dash** zrzuca jedną,
  - **Boomshroom** w pobliżu zrzuca wszystkie (i zabija te w wodzie).
- **Ochrona:** **Waders** (pijawki się nie przysysają, płycizna bez spowolnienia) i **Honey Tea** (przez 2 min pijawki odpadają same po 2 s).
- Pijawek nie zabija się z pistoletu (za małe i pod wodą): to teren, nie przeciwnik.

## Reżyser przeciwników

Ten sam co w lesie (punkty, zakup grupy, poza kamerą, limit 12, znikanie ponad 90 m), uogólniony tak, żeby każdy biom podawał swoją listę stworzeń i swój „sposób pojawienia się”. Na bagnie: wynurzenie z wody (płycizna albo głębia, nigdy na lądowisku przez pierwsze 20 s). Każde zabójstwo +2 Przebudzenia, jak w lesie.

Szkice: `marsh_stage1_1_creatures.png`, `marsh_stage1_1c_shoebill_basilisk.png`.

| Stworzenie | Życie | Koszt | Co robi | Jak sobie radzić |
|---|---|---|---|---|
| **Razorwing** (stado 2–4) | 15 | 4 | Ważka wielkości ptaka z brzytwami na skrzydłach. Krąży, potem rzuca się z boku (zygzak), ugryzienie 8 | strzał w zawisie przed atakiem, dash w bok |
| **Puffer Frog** (2–3) | 20 | 5 | Siedzi na kępach. Gdy gracz podejdzie na 3 m, nadyma się (1 s, widać toksyczne worki) i wypuszcza **chmurę toksyny** r 3,5 m na 4 s (5/s). Zostaje jako pułapka | strzelać z daleka, nie podchodzić; z chmury wyjść |
| **Stilt Shoebill** | – | stały | Wysoki ptak na szczudłach, 10 na mapę, stoi w płyciźnie. Kto podejdzie na 4 m, dostaje dziobem (16). Bije też stworzenia, więc można go użyć. Strzał go płoszy (odlatuje na inną płyciznę), nie da się go zabić | obchodzić albo przepłoszyć; wciągać w niego pościg |
| **Bog Basilisk** (1) | 90 | 14 | Jaszczur z grzebieniem, biega **po wodzie**. **Spojrzenie:** gdy gracz patrzy na niego (jest w kadrze, blisko środka), spowalnia do ×0,4. Ugryzienie 18 | patrzeć w bok, strzelać z biodra, Snapper |

- **Łup:** wspólny **Toxin Gland** (gruczoł z toksyną, z każdego stworzenia bagna z szansą 40%). Służy do przepisów w warsztacie (Waders).
- **Uwaga:** Puffer Frog i Stilt Shoebill są też na liście Żabiego Wykrotu (łąka, Biomy_etapy). Na bagnie są u siebie, a w Wykrocie byłyby zapowiedzią bagna. Do decyzji (pytanie 4).

## Miejsca

- **Głębiny** (stawy i środek kanałów, szkic `marsh_stage1_6_deep_pool.png`): brodzenie po pierś, bardzo wolno. Na tafli **tęczowe smugi kożucha** (olej z żelaza) = pod spodem **Bog Iron**. Stoisz w kożuchu i trzymasz **E** przez 2 s (farmer sięga pod wodę). 6–10 kożuchów na mapę. W jednym stawie **zatopiona skrzynia** z reliktem (artefakt). W głębi nie ma pijawek, ale idzie się długo, a reżyser lubi stamtąd wypuszczać.
- **Kościany Kurhan** i **arena Bogmawa**: jak w szkicu poziomu (już są w grze testowej).
- Reszta świata jak w szkicu: wierzby z koralikami, Blackroot, ogniki nocą, koc mgły.

## Bonepicker (mini-boss, Kościany Kurhan)

Szkice: `marsh_stage1_2_bonepicker.png`, `marsh_stage1_2b_bonepicker_close.png`. Sęp z łysą różową szyją, kryzą z piór i ciemnymi, postrzępionymi skrzydłami (rozpiętość ok. 4 m). Gniazdo z kości i patyków na zboczu, między żebrami olbrzyma. Życie 300.

1. **Faza 1, nurkowanie.** Krąży nad kurhanem. Przed atakiem na ziemi pod graczem **rośnie cień** (1,5 s), potem sęp spada. Trafienie: 12 obrażeń i **kradnie 1 przedmiot z plecaka** (losowy, świeci mu w szponach), po czym leci do gniazda. Trafiony w locie **upuszcza przedmiot** (spada na ziemię). Kiedy nie zdążysz, przedmiot leży w gnieździe (do odzyskania po walce).
2. **Faza 2 (poniżej 50%), na ziemi.** Ląduje i walczy pieszo: **bicie skrzydłami** (fala, odrzut, 10), **rzut kością** (łuk, 14). Żebra dają osłonę przed kośćmi.
- **Nagroda:** wszystko z gniazda (skradzione rzeczy + 2–3 losowe znajdźki), **nasiona Honeybell ×3**, projekt **Bone Meal**, surowiec **Old Bones** (×4; Bone Meal = 2 Old Bones daje 2 worki).
- **W grze (2026-11-26):** cień rośnie 1,5 s i przez pierwsze 0,85 s idzie za graczem, potem staje (wtedy da się uciec biegiem albo dashem); sęp budzi się po wejściu na kurhan. Nagrody z sępa leżą tam, gdzie zginął, łupy wypadają z gniazda.

## Bogmaw Elder (boss, 2 fazy, arena)

Szkice: `marsh_stage1_3_bogmaw_phase1.png`, `marsh_stage1_3c_bogmaw_side.png`, `marsh_stage1_3b_bogmaw_phase2.png`. Żabo-krokodyl ok. 11 m: płaski, szeroki łeb z wyłupiastymi oczami na kopułach, krzywe zęby, ciemna mokra skóra z nieregularnymi płytami, żółtawy brzuch. Życie 650.

1. **Faza 1, zasadzki z wody.** Pływa pod błotnym jeziorem. Przed atakiem na powierzchni **krąg bąbli (1 s)**, potem wyskok z ugryzieniem (22). Czasem **chwyta i wciąga** do jeziora: 3 dashe, żeby się wyrwać (inaczej 8/s). Między atakami wynurza **oczy** (słaby punkt, ×2 obrażeń). Co jakiś czas **ryk**: fala uderzeniowa po arenie (przeskoczyć).
2. **Faza 2 (poniżej 50%), grzęzawisko.** Tarza się, cała arena zamienia się w błoto (prędkość ×0,5). **Wyskakuje dokładnie pod graczem:** 1,2 s wcześniej pod stopami wybrzusza się błoto (pierścień z bąblami). **Kępy-wysepki** są bezpieczne (tam nie wyskoczy, ale trzeba z nich schodzić, bo znikają po 6 s). **Snapper** postawiony na błocie łapie go przy wyskoku (ogłuszenie 3 s).
- **Nagroda:** projekt **Rice Paddy** + ryż ×4, **Bogmaw Tooth** (trofeum/surowiec), odblokowanie etapu 2, latarnia ląduje przy arenie.

## Przedmioty i nagrody (P1)

Szkic: `marsh_stage1_5_items.png`.

| Co | Skąd | Co daje |
|---|---|---|
| **Toxin Gland** (surowiec) | stworzenia bagna | przepisy w warsztacie |
| **Bog Iron** (ruda) | kożuchy w Głębinach | Waders, maszyny; nowy metal w bazie |
| **Waders** | projekt w dziupli olbrzymiego drzewa, warsztat: 2 Toxin Gland + 3 Bog Iron | płycizna bez spowolnienia, pijawki się nie przysysają |
| **Honey Tea** | Honeybell (kuchnia w bazie) | 2 min: pijawki odpadają same |
| **Honeybell** (nasiona) | Bonepicker | nowa uprawa w bazie (dzwonki z miodem, świecą nocą) |
| **Bone Meal** | projekt od Bonepickera, z Old Bones | nawóz: roślina rośnie dwa razy szybciej do zbioru |
| **Rice Paddy** | Bogmaw Elder | grządka wodna w bazie, ryż (do dania Rice Bowl: +40 max zdrowia) |
| **Bogmaw Tooth** | Bogmaw Elder | trofeum, później do broni/narzędzi |
| **Marsh Map** | handlarz Sporekinów w lesie | wejście na bagno |

## Wejście na bagno

Zamiast przycisku „Mist Marsh (test)”: po pokonaniu Puffkinga handlarz Sporekinów w lesie sprzedaje **Marsh Map** (mapa ich rodzinnego bagna). Kupienie odblokowuje cel „Mist Marsh” na ekranie wyprawy. W buildzie debug bagno dalej zawsze dostępne.

## Pływanie

Zostaje brodzenie po pierś w głębi (bez pływania). Wystarcza do etapu 1, a pływanie z animacjami i nurkowaniem lepiej zostawić na etap 2 albo Rozlewiska.

## Baza danych

Wpisy dla: pijawek, Razorwing, Puffer Frog, Stilt Shoebill, Bog Basilisk, Bonepicker, Bogmaw Elder, Bog Iron, Honeybell, Waders, olbrzymie drzewo.

## Kolejność robienia (po akceptacji szkiców)

1. ~~Reżyser uogólniony na biomy + wynurzenie z wody + Razorwing i Puffer Frog.~~ Zrobione 2026-11-21 (+ Toxin Gland i wpisy w bazie danych; zrzut `marsh_ingame_8_creatures.png`).
2. ~~Pijawki: Leech Bed, kilwatery, przyssanie, odpadanie (sucho, dash, Boomshroom), modele na farmerze.~~ Zrobione 2026-11-25 (16 łęgów na mapę, w każdym 5-7 pijawek, odnawiają się co 40 s; zrzut `marsh_ingame_13_leeches.png`). Ochrona (`LeechSwarm.immune`) czeka na Waders i Honey Tea (krok 5).
3. ~~Stilt Shoebill, Bog Basilisk (spojrzenie).~~ Zrobione 2026-11-25 (10 czapli na mapę; bazyliszek od reżysera, koszt 14; zrzut `marsh_ingame_14_shoebill_basilisk.png`).
4. ~~Głębiny: kożuchy i Bog Iron, zatopiona skrzynia.~~ Zrobione 2026-11-25 (6-10 kożuchów, skrzynia w najgłębszym stawie; zrzuty `marsh_ingame_15_iron_film.png`, `marsh_ingame_16_sunken_crate.png`).
5. ~~Waders (projekt w dziupli olbrzymiego drzewa, przepis w warsztacie) i Honey Tea (kuchnia).~~ Zrobione 2026-11-26 (projekt na najwyższej hubie olbrzyma najbliższego lądowiska, przed dziuplą; Honey Tea z 2× Honey, a miód da Honeybell w kroku 6; zrzut `marsh_ingame_17_waders_plan.png`). ~~Przystań Sporekinów~~ usunięta z planu (decyzja autora 2026-11-25).
6. ~~Bonepicker (cień, kradzież, gniazdo, faza na ziemi) + Honeybell, Bone Meal.~~ Zrobione 2026-11-26 (gniazdo z kości obok żeber; Bone Meal przyspiesza wzrost dwa razy do zbioru; miód z Honeybell odblokowuje Honey Tea; slot 5 w bazie przełącza nasiona spoza paska; zrzuty `marsh_ingame_18..20_*.png`, `crop_honeybell_*.png`).
7. ~~Bogmaw Elder (obie fazy) + Rice Paddy, Marsh Map, wpisy w bazie danych, test całego etapu.~~ Zrobione 2026-11-26 (chwyt uwalniają 3 naciśnięcia dashu bez czekania na odnowienie; kępy-wysepki wynurzają się na nowo; Rice Paddy to budowla w bazie, ryż idzie do dania Rice Bowl, +40 max zdrowia; Marsh Map kosztuje 3 Mycelium Fiber + 2 Glow Spores; zrzuty `marsh_ingame_21..23_*.png`, `crop_rice_paddy_day.png`). **Etap 1 skończony.**

## Pytania do autora

1. ~~Handel na Przystani~~ (Przystań usunięta 2026-11-25; Waders z projektu w dziupli, przepis 2 Toxin Gland + 3 Bog Iron).
2. ~~**Pływanie:** zostaje brodzenie w etapie 1?~~ Zostało brodzenie (przyjęte z propozycji).
3. ~~**Wejście:** Marsh Map od handlarza w lesie, czy coś innego?~~ Marsh Map u handlarza Sporekinów po Puffkingu (w grze od 2026-11-26).
4. **Puffer Frog i Stilt Shoebill** są też w planie Żabiego Wykrotu na łące. Zostawić w obu miejscach, czy na łące dać inne?
5. **Rice Paddy:** w Biomy_etapy ryż jest też nagrodą za Old Croakera (Żabi Wykrot). Ryż z bagna, a Croaker daje coś innego?
6. Szkice stworzeń, Bonepickera, Bogmawa i przedmiotów: zaakceptowane 2026-11-21.
