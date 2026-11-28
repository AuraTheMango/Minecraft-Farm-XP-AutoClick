# Minecraft-Farm-XP

Une petite interface Windows pour envoyer des clics gauches à Minecraft Java en arrière-plan, sans déplacer la souris.

## Démarrage

1. Télécharge les fichiers du dépôt et conserve-les dans le même dossier.
2. Lance Minecraft Java, entre dans ta partie et place le viseur face aux mobs de la ferme.
3. Désactive la pause à la perte de focus avec **F3 + P** dans Minecraft. Vérifie le message du jeu.
4. Utilise le mode fenêtre ou fenêtre sans bordure et garde Minecraft non réduit.
5. Double-clique sur **Lancer-Farm.cmd**.
6. Sélectionne la fenêtre du jeu ; utilise **Actualiser** si elle n'apparaît pas.
7. Règle le délai entre les frappes, puis appuie sur **F6** pour démarrer.
8. Tu peux passer à une autre application avec **Alt + Tab**.

Le script utilise Windows PowerShell et les bibliothèques Windows intégrées. Il ne nécessite pas de mod Minecraft ni d'installation supplémentaire.

## Commandes

| Commande | Effet |
| --- | --- |
| F6 | Démarrer / arrêter les clics |
| F8 | Arrêter les clics |
| Actualiser | Rechercher les fenêtres Minecraft Java |
| Délai | Régler l'intervalle de 100 à 10 000 ms ; 800 ms par défaut |
| Fermer l'interface | Arrêter et quitter le script |

Les raccourcis sont globaux : ils fonctionnent aussi quand une autre application a le focus. S'ils sont déjà réservés, un message l'indique et les boutons de l'interface restent disponibles.

## Fonctionnement et limites

- Les messages de clic sont envoyés uniquement à la fenêtre sélectionnée, sans l'activer.
- La fermeture ou la réduction de cette fenêtre arrête les clics.
- Le compteur indique les frappes envoyées, sans confirmer leur prise en compte par le jeu.
- Le fonctionnement en arrière-plan dépend du client et des mods. Il a été confirmé par l'utilisateur sur son profil NeoForge 1.21.1.
- Le script ne détecte pas les zombies et ne déplace pas le viseur : les mobs doivent passer devant celui-ci.
- Les menus du jeu, le chat et l'écran de mort ne sont pas détectés. Arrête les clics avec F8 avant de les utiliser.
- Lance Minecraft et le script avec des droits compatibles, de préférence sans mode administrateur.
- Utilise une seule instance du script à la fois.

Le lanceur utilise `ExecutionPolicy Bypass` uniquement pour son processus PowerShell ; il ne change pas la configuration permanente de Windows.

## Fichiers

| Fichier | Rôle |
| --- | --- |
| `Minecraft-Farm.ps1` | Interface, raccourcis et envoi des clics |
| `Lancer-Farm.cmd` | Lanceur à double-cliquer |
| `LIRE-MOI.txt` | Instructions en texte brut |

## Vérifications

Depuis le dossier du dépôt, avec Windows PowerShell :

```powershell
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File .\Minecraft-Farm.ps1 -Check
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File .\Minecraft-Farm.ps1 -SelfTest
```

`-Check` compile le code de l'interface. `-SelfTest` vérifie sa création et l'envoi/réception d'une paire de messages de clic sur une fenêtre de test, sans changer le focus. Ces vérifications n'envoient pas de clic à Minecraft.

Référence technique : [PostMessageW — Microsoft Learn](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-postmessagew).
