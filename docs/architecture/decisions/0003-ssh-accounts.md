# ADR 0003: SSH-accounts en sleutelbeheer

- Status: voorgesteld
- Datum: 2026-11-12

## Context
Meerdere teamleden beheren edge01, media01 en game01. Toegang gebeurt enkel met SSH-sleutels (geen wachtwoord, geen root) en enkel voor leden van de groep `sshadmins`.

## Beslissing
Één beheeraccount `ppadmin` op elke VM, met een eigen publieke sleutel per teamlid in `~/.ssh/authorized_keys`. Elk teamlid gebruikt een eigen sleutelpaar, zodat een sleutel individueel kan worden ingetrokken. Alleen `ppadmin` zit in `sshadmins`.
<!-- Kies je in plaats daarvan een eigen account per persoon, pas deze sectie dan aan. -->

## Motivatie
- Eenvoudig te beheren op drie VM's met een klein team.
- Een verloren of gecompromitteerde sleutel verwijder je uit `authorized_keys` zonder andere leden te raken.
- Labomgeving: geen aparte audit trail per persoon vereist.

## Gevolgen
- In de logs staat altijd `ppadmin`; wie handelt, is enkel af te leiden uit de sleutel (`sshd -T` / auth-log toont de key fingerprint).
- Een nieuw teamlid wordt toegevoegd met `ssh-copy-id`; vertrekkende leden worden verwijderd uit `authorized_keys`.
- Privésleutels staan nooit in Git.

## Alternatief
Eigen account per persoon: betere audit trail per gebruiker, maar meer beheer (gebruikers, groepen en sudo op elke VM).
