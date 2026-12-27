# Próba nowego bagna

Nowe bagno jest włączone w grze od 2026-12-26. Ta próba (ok. 10 minut) sprawdza płynność i czytelność prawdziwej walki.

## Uruchomienie

W PowerShellu, w folderze gry:

```powershell
& "D:\Programy\Godot\Godot_v4.7.2-stable_win64_console.exe" --path . --print-fps *>&1 | Tee-Object docs\bagno_proba_fps.txt
```

- Gra używa Twojego zwykłego zapisu. Jeśli chcesz go zachować bez zmian, zrób przedtem kopię.
- Farma i menu mają jeszcze stary wygląd.
- Licznika na ekranie nie ma. Liczba klatek co sekundę trafia do konsoli i do pliku `docs/bagno_proba_fps.txt`, który agent potem odczyta.

## Co zrobić

1. Na farmie przejdź przez bramę i wybierz wyprawę **Mist Marsh**.
2. **Dzień:** przejdź od lądowiska nad wodę, pod olbrzyma i na kurhan.
3. **Walka:** znajdź różowe pałki w wodzie, to łęg pijawek. Walcz tam z żabami i innymi stworami.
4. **Noc:** F8 przesuwa zegar o 2 godziny. Noc zaczyna się bez latarki, F ją zapala. Powtórz spacer i walkę przy pijawkach.
5. Poczekaj na burzę, jeśli przyjdzie.

## Na co patrzeć

- Czy gra gdzieś wyraźnie zwalnia? Cel to 60 klatek na sekundę. Zapisz miejsce i porę.
- Czy widać wrogów, pijawki, znajdźki i brzeg wody, także w nocy bez latarki?
- Czy fala światła od kroków pomaga, czy przeszkadza?

## Co już wiemy

Pomiar walki nocą w łęgu pijawek: karta potrzebuje ok. 16,9 ms na klatkę przy limicie 16,7 ms, na brzegu wody 15,3 ms. Szczegóły: [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md), krok 7.
