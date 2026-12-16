# Snd koodiülevaatus · 16.12.2026

Kolm agenti vaatasid läbi heliväljundite halduse, valija ning Alfredi käsud ja keelevaliku. Xcode’i töökoopia kompileerus edukalt. Allpool on staatilise analüüsi leiud ja soovitatud kontrollid. Käitumist seadmetel ega Alfredis ei testitud.

## 1. Väljundi vahetuse kinnitamine

- **Kõrge prioriteet** · `AudioOutputs.swift:54–60`. Kohe pärast kirjutamist loetud vaikeväljund võib olla veel vana. Sel juhul teatab rakendus ebaõnnestumisest ka siis, kui vahetus lõpuks õnnestub. Registreerida enne kirjutamist Core Audio omaduse kuulaja, kontrollida väärtust ka kohe ning piirata ooteaega põhilõime blokeerimata. Eemaldada kuulaja kõigil lõpetamisteedel. Testida kohest, hilinenud ja puuduvat kinnitust nii valijas kui ka käsureal.

## 2. Valija ja seadmete loend

- **Keskmine** · `Picker.swift:77–79, 188–203, 249–250`. Menüü avamine valib tabelis uuesti aktiivse väljundi. Valida nooltega teine rida, avada ja sulgeda menüü ning vajutada Return. Kinnituma peaks nooltega valitud seade. Säilitada värskendamisel valik UID järgi, kui seade on alles.
- **Keskmine** · `Picker.swift:116–118, 188–203`. Avatud valija võib näidata aegunud loendit või aktiivset väljundit. Jälgida seadmete ja vaikeväljundi muutusi ning värskendada vaadet põhilõimel. Kontrollida kõrvaklappide ühendamist, eemaldamist ja väljundi vahetamist süsteemiseadetes.
- **Keskmine** · `AudioOutputs.swift:16–23`. Seadmete lisandumisel suuruse päringu ja lugemise vahel võib puhver jääda väikeseks. Korrata mõlemat päringut piiratud arv kordi vea `kAudioHardwareBadPropertySizeError` korral. Testida muutuvat seadmete arvu ja püsivat viga.
- **Keskmine** · `Picker.swift:111–114, 279–294`. Teavitusloa vastust oodates on aken peidus ja rakendus eirab taasavamist. Hoida esimese loaküsimuse ajal valija nähtaval. Kontrollida taasavamist enne vastamist ning nii loa andmist kui ka keeldumist.

## 3. Alfred ja keelevalik

- **Keskmine** · `AlfredCommand.swift:60–64`. Kahel samanimelisel mitteaktiivsel väljundil on ühesugune pealkiri ja alapealkiri. Lisada kattuvate nimede korral nähtav eristaja. Kontrollida, et kummagi valik edastab õige UID.
- **Madal** · `AlfredCommand.swift:15, 32–37`. Ilma UID-ta käsk `--alfred-select` teatab puuduva argumendi asemel seadme puudumisest. Kontrollida argumenti enne seadmete päringut. Testida puuduvat, tühja ja tundmatut UID-d ning veenduda, et veateade läheb standardveavoogu ja lõpetamiskood on nullist erinev.

Failis `SndLanguage.swift` konkreetset viga ei leitud.
