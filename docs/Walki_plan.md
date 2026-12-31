# Walki z bossami: plan

Stan na 2026-12-31. **W grze są Struny, Kosa i Kokon Królowej, reszta to pomysły.** Kod powstaje dopiero po zgodzie autora na konkretny atak.

Kolejność: Królowa Pająków, Puffking, Rot Shepherd. Arena testowa broni i ruchu ma osobny opis: [Walka_plan.md](Walka_plan.md).

## Zasady

- Trudność z nowych ataków, a nie z samych większych liczb.
- Każdy cios ma zapowiedź i da się go uniknąć.
- Bez przywoływania drobnicy i bez śladów prowadzących do Królowej.
- Danger zostaje: +15% obrażeń co 5 minut, siła bossa ustala się na starcie walki.
- Każdy nowy atak, który widać, zaczyna się od szkicu.

## Królowa przed zmianami

Tak było do 2026-12-31. Struny, Kosa i Kokon są opisane niżej. Liczby z tabeli `TUNE` w `scripts/expedition/spider_queen.gd`, bez premii Danger. Gracz ma 100 zdrowia.

| Atak | Zapowiedź | Cios | Kiedy |
|---|---|---|---|
| Szczudło | czerwony krąg: 0,9 s, potem dwa razy 0,6 s | 3 × 20, promień 1,7 m | gracz bliżej niż 8 m |
| Nici | pięć czerwonych linii, 1 s | 8, potem przez 5 s spowalniają; długość 17 m | co trzeci atak albo gdy gracz jest dalej |
| Spadek | czerwony krąg, 1,8 s nad ziemią | 26, promień 4,6 m | co trzeci atak od połowy zdrowia |

- Zdrowie 600, chodzi 3 m/s, między atakami 1 s przerwy.
- Po trzech ciosach grzęźnie na 2,2 s, po spadku stoi 1,8 s. Wtedy najłatwiej trafić w czerwony worek (×2).

## Dlaczego jest za łatwa

Wnioski z kodu i obliczeń, niesprawdzone w grze.

1. **Ginie, zanim coś pokaże.** Czas ciągłego strzelania bez pudła:

   | Pistolet | w ciało | w czerwony worek |
   |---|---|---|
   | zwykły | ok. 17 s | ok. 8 s |
   | Mk2 | ok. 8 s | ok. 4 s |

   Trzy ciosy z odpoczynkiem i nici trwają razem ok. 9 s, więc spadek gracz widzi raz albo wcale.
2. **Wystarczy iść w bok.** Krąg celuje tam, gdzie gracz jest, a nie tam, gdzie będzie. Spindler już przewiduje ruch, Królowa nie.
3. **Z daleka jest bezpiecznie.** Pistolet sięga 30 m, szczudło ok. 8, nici 17. Królowa chodzi wolniej (3 m/s) niż gracz (5, w biegu 8,5).
4. **Jedno zagrożenie naraz.** Nici tylko spowalniają, a podczas spowolnienia zwykle nic groźnego się nie dzieje.
5. **Po połowie zdrowia zmienia się mało.** Dochodzi jeden atak, rytm zostaje ten sam.

## Pomysły na Królową

**Wybór autora (2026-12-31): Struny, Kosa i Kokon (1, 2, 6).** Robimy je po kolei, każdy zaczyna się od szkicu do akceptacji. Pozostałe czekają.

⭐ = polecane.

1. ⭐ **Struny:** nici nad kotliną drżą na czerwono, a na ziemi pojawiają się pod nimi czerwone pasy; po chwili nici spadają, więc stań między pasami.
2. ⭐ **Kosa:** Królowa odciąga ramię daleko w bok i zamiata nim nisko dookoła siebie; przeskocz je albo odbiegnij.
3. ⭐ **Wahadło** (od połowy zdrowia): Królowa zawisa na nici i przelatuje nisko przez kotlinę po czerwonym pasie, tam i z powrotem; zejdź z pasa i strzelaj w worek, gdy mija.
4. **Ściana:** przez całą kotlinę sunie zasłona z jedwabiu z jedną dziurą; dobiegnij do dziury.
5. **Zatrzask:** fałdy drżą, a pod Królową świeci czerwony krąg; wybiegnij, zanim się zatrzasną.
6. **Kokon:** gruba nić leci prosto w gracza; uskocz, a jeśli cię owinie i zacznie ciągnąć, wyrwij się trzema dashami.
7. **Trzy kokony:** Królowa chowa się w górze, wiszą trzy takie same kokony, a czerwony żar widać tylko w jednym; strzel w niego, zanim spadnie na ciebie.

### Struny: w grze (2026-12-31), do oceny w graniu

Kadry z gry: `art/source/sketches/queen_2_strings_ingame.jpg`, szkic: `queen_1_strings.jpg`. Autor przyjął szkic i poprosił o utrudnienie: struny także w poprzek i pod kątem.

| Zdrowie Królowej | Co się dzieje | Zapowiedź |
|---|---|---|
| ponad 2/3 | jedna fala, za każdym razem pod innym kątem | 1,5 s |
| od 2/3 | druga fala w poprzek pierwszej (55–125 stopni) | 1,5 s, potem 1,15 s |
| od 1/3 | obie naraz, w kratę, z szerszymi odstępami | 1,8 s |

- 22 obrażenia. Skok nie pomaga, bo nić spada z góry.
- Jeden pas zawsze przechodzi przez gracza, reszta układa się losowo aż do ścian. Między pasami jest co najmniej 2,4 m.
- To jej pierwszy atak po przebudzeniu, potem co czwarty. Kto trzyma się dalej niż 8 m, przed spadkami dostaje go co drugi raz.
- Leżące liny znikają po 1,2 s i nic nie robią.
- **Nie działają na krawędzi kotliny**, tylko na dnie.
- **Kod:** `scripts/expedition/queen_strings.gd` i liczby `strings_*` w `SpiderQueen.TUNE`. Test: `test_spiders`. Podgląd i pomiar: `tests/_fight_look.tscn` z `-- look=new shots measure night`.
- **Czas nocą** (GTX 1050, 1920 × 1080): karta ok. 12,7 ms, cała klatka ok. 13,3, 95% do 13,7. Pojedyncze klatki do 30 ms, głównie za pierwszym razem.

### Kosa: w grze (2026-12-31), do oceny w graniu

Kadry z gry: `art/source/sketches/queen_4_scythe_ingame.jpg`, szkic przyjęty przez autora: `queen_3_scythe.jpg`.

1. **Zapowiedź, 1,2 s:** ramię w bok i nisko, czerwone koło o promieniu 8 m, strzałki biegną w stronę ruchu. Kierunek jest losowy.
2. **Sygnał, 0,16 s:** zastyga i błyska, jak przy Strunach.
3. **Cios, 1,5 s:** Królowa obraca się cała, jak wrzeciono. Ramię rani tam, gdzie właśnie jest: 24 obrażenia i odrzut. Część koła, którą już minęło, blednie.
4. **Po ciosie** grzęźnie na 1,5 s przodem do miejsca, w którym gracz stał na początku.

| Zdrowie Królowej | Co się dzieje |
|---|---|
| ponad 2/3 | jeden obrót |
| od 2/3 | po 1,3 s drugi, w przeciwną stronę |
| od 1/3 | drugi jest szybszy: 1,1 s |

- **Unik:** skok (stopy wyżej niż 0,8 m) albo wyjście z koła. Między przejściami jest zawsze co najmniej 1,3 s, a skok trwa 1,1 s.
- **Kiedy:** co czwarty atak, gdy gracz jest bliżej niż 8 m.
- **Kod:** `scripts/expedition/queen_scythe.gd` (koło na ziemi) i liczby `scythe_*` w `SpiderQueen.TUNE`. Test: `test_spiders`. Podgląd: `tests/_fight_look.tscn` z `-- look=new scythe shots measure`.
- **Czas w dzień, bez Spindlerów w kadrze** (GTX 1050, 1920 × 1080): karta ok. 11,9 ms, klatka ok. 12,6, 95% do 12,9, jedna klatka 23,9.

### Kokon: w grze (2026-12-31), do oceny w graniu

Kadry z gry: `art/source/sketches/queen_6_cocoon_ingame.jpg`, szkic przyjęty przez autora: `queen_5_cocoon.jpg`.

1. **Zapowiedź, 1,3 s:** Królowa podnosi ramię z kłębkiem jedwabiu, a czerwony pas szeroki na 1,6 m idzie za graczem. Na ostatnie 0,45 s staje. Kończy się na ścianie albo na pierwszej przeszkodzie.
2. **Sygnał, 0,16 s:** zastyga i błyska, jak przy Strunach i Kosie.
3. **Strzał:** gruba nić leci środkiem pasa, 40 m/s.
   - **Pudło:** nić wbija się w ziemię, a Królowa stoi 1,5 s. Wtedy łatwo trafić w worek.
   - **Trafienie:** 10 obrażeń, trzy zwoje na farmerze i napis „Dash to break free!”.
4. **Ciągnięcie, 2,5 s** z każdej odległości. Farmer nie chodzi i nie strzela. Każde naciśnięcie dasha zrywa jeden zwój, bez czekania na odnowienie, a trzecie uwalnia. Potem dash jest od razu gotowy.
5. **Kto się nie wyrwie,** dostaje ramieniem 24 i leci w tył. Tuż przed ciosem Królowa znowu błyska.

- **Unik:** krok albo dash w bok, gdy pas stanie, albo schowanie się za czymś twardym. Skok nie pomaga.
- **Od kiedy:** od 2/3 zdrowia, zamiast co drugich Nici. Od 1/3 po pudle leci druga nić, z zapowiedzią 0,9 s. Bliżej niż 6 m nie strzela.
- **Ze Strunami i Kosą:** nigdy naraz. Po wyrwaniu się następna jest Kosa, gdy gracz jest bliżej niż 8 m, a dalej Struny. Oba mają pełną zapowiedź.
- **Kto walczy blisko,** zobaczy Kokon rzadko: z bliska Nici wypadają co czwarty atak, a od połowy zdrowia zastępuje je spadek.
- **Krawędź i wysokie schody:** nie sięga, wtedy zostają Nici.
- **Gracz nie zostaje w więzach:** są odnawiane co klatkę, więc puszczają same, gdy Królowa zginie albo zniknie. Gdy gracz zaczepi o przeszkodę, nić pęka bez ciosu.
- **Kod:** `scripts/expedition/queen_cocoon.gd` (wygląd), `cocoon_*` i `reel_*` w `SpiderQueen.TUNE`, więzy w `Player.bind()`. Test: `test_spiders`. Podgląd: `tests/_fight_look.tscn` z `-- look=new cocoon shots measure`.
- **Czas, bez Spindlerów w kadrze** (GTX 1050, 1920 × 1080): w dzień karta 12,3 ms, klatka 12,9, 95% do 13,3. Nocą karta 12,8, klatka 13,5, 95% do 13,9. Jedna klatka ok. 23 ms, gdy nić pojawia się pierwszy raz.

### Wspólny sygnał przed ciosem: w Strunach, Kosie i Kokonie

Punkt wyjścia autora: *Silksong*, czyli błysk, krótkie zatrzymanie potwora i dźwięk przypisany do ataku.

1. Królowa zaczyna zamach, a na ziemi widać czerwony znak.
2. Tuż przed ciosem zastyga na ok. 0,16 s, błyska na czerwono (biel znaczy trafienie gracza) i słychać dźwięk tego ataku.
3. Po ciosie ma chwilę odsłonięcia.

Liczba jest na początek, do sprawdzenia w grze. Zatrzymuje się tylko Królowa, nie cała gra.

### Dlaczego te trzy

- **Struny** karzą stanie daleko, **Kosa** stanie blisko, a **Wahadło** zmienia drugą połowę walki. Każdy wymaga innego ruchu: ustaw się, skocz, zbiegnij.
- Struny pasują do nici, które już wiszą nad kotliną. Kosa używa ramienia, które Królowa już ma.
- Kokon przypomina chwyt Bogmawa z bagna, dlatego jest niżej.

### Do sprawdzenia przy budowie

- **Długość walki.** Przy dzisiejszym zdrowiu Królowa zginie, zanim pokaże nowe ataki. Dać jej więcej zdrowia czy krócej odsłaniać worek, ustalimy z autorem po pierwszym ataku.
- **Skok** sięga ok. 1,5 m i trwa ok. 1,1 s (z obliczeń). Ramię Kosy musi iść niżej, także na nierównej ziemi.
- **Dwa trafienia.** Po ciosie gracz ma 0,5 s ochrony, więc szybszy drugi cios nic nie zrobi.
- **Krawędź kotliny.** Nici Królowej sięgają gracza na górze, gdy podejdzie ona pod ścianę po jego stronie: na krawędzi i do ok. 9 m za nią. Policzone na 12 mapach (2026-12-31), bez prawdziwej walki. Zadają tylko 8 obrażeń i spowalniają. Szczudło i spadek tam nie sięgają, a krawędź jest ok. 13 m nad dnem, więc gracz na górze jest prawie bezpieczny. Struny spadają na dno, więc same tego nie naprawią.
- **Płynność.** Cała klatka w walce trwa dziś do 13,5 ms (95% klatek), cel to 15. Nowe nici muszą być nieprzezroczyste.

## Pająki poza Królową: pomysły czekają

Autor na razie nie chce pytań o te pająki.

- **Kołowrotek:** zwija się i toczy po czerwonej smudze; odskocz w bok, a może ugrzęznąć w trzonie.
- **Nożyce:** zamiata dwiema nogami przy ziemi; przeskocz.
- **Kolce z ziemi:** do gracza biegnie pękająca linia ze szpicami; zejdź z linii.
- **Harpun:** nić przyciąga gracza; schowaj się za trzonem albo ją przestrzel.
- **Kłębki:** trzy kłębki pękają po 2 s; odejdź albo rozstrzel je wcześniej.
- **Żagiel:** idzie z siecią między nogami; obiegnij go z boku.

Kosa Królowej jest podobna do Nożyc, a Ściana do Żagla. Jeśli wejdą u Królowej, pająkom lepiej dać inne.

**Znana luka:** z krawędzi kanionu można strzelać w dół do Spindlerów, a one tam nie sięgają.

## Puffking i Rot Shepherd: później

Pomysły dopiszemy, gdy przyjdzie ich kolej. Do zapamiętania: żaden nie ma jeszcze stałego małego czułego punktu z [Wrogowie_zasady.md](Wrogowie_zasady.md). Dziś mają tylko chwile, w których każde trafienie boli mocniej (Puffking ×2, pasterz ×3).

## Pomysły autora

(miejsce na dopiski)
