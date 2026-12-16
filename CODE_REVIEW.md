# Snd koodiülevaatus · 16.12.2026

## Tehtud parandused

- Core Audio kuulaja registreeritakse enne väljundi vahetamist. Tulemust kontrollitakse kohe, muutuse korral ja kahe sekundi pikkuse ooteaja lõpus. Registreerimisvea korral katkeb vahetus enne kirjutamist.
- Valija jälgib seadmete ja vaikeväljundi muutusi. Kuulaja registreerimisvea korral logitakse viga ja loendit värskendatakse iga kahe sekundi järel. Puhvri suuruse vea korral korratakse loendi lugemist kuni kaks korda.
- Valik järgib aktiivset väljundit kuni kasutaja valib ise rea. Menüü avamisel ja loendi muutumisel säilib kasutaja valik UID järgi.
- Teavitusloa ootamise ajal saab väljundit uuesti valida. Varasema toimingu lõpetamine ei sulge uuemat valikut.
- Alfred nummerdab samanimelised väljundid UID järgi sorditud loendis. Number võib seadmete lisandumisel muutuda. Käsu argument on endiselt täielik UID. Puuduva UID korral kuvatakse kasutusjuhis.
- Rakendus ja Alfredi töövoog nõuavad macOS 26 ning Apple Siliconit.

## Kontrollimine

Käivita projekti juurkaustas `swift test`. Swift Testingu testid kontrollivad valikuloogikat, korduvaid nimesid ning kohest, hilinenud ja tähtajaks saabumata kinnitust. Testid ei muuda Maci heliväljundit.

## Veel käsitsi kontrollida

1. Ühenda ja eemalda USB- või Bluetooth-seade avatud valijaga. Vaheta vaikeväljundit süsteemiseadetes.
2. Vali nooltega teine rida, ava ja sulge menüü ning kinnita Returniga. Kontrolli tegelikku heliväljundit.
3. Proovi esimese teavitusloa küsimise ajal uut valikut ning kontrolli nii loa andmist kui sellest keeldumist.
4. Ava Alfredis kaks samanimelist väljundit ja kontrolli kummagi valiku tulemust.
