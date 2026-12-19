[English](../README.md) · [Deutsch](README.de.md) · **Français** · [Italiano](README.it.md)

# HomePad pour macOS

HomePad transforme un iPad en tableau de bord pour votre Mac. Le serveur intégré tourne dans la barre des menus. Safari suffit sur l’iPad. Vous pouvez suivre vos compilations, consulter la météo et votre agenda ou afficher des photos.

![Vue du jour avec des données de démonstration](Heute.png)

## Installation

Utilisez macOS 14 ou une version ultérieure et Xcode avec Swift 6.2 ou plus récent. Le premier lancement de la compilation nécessite une connexion Internet.

```sh
git clone https://github.com/Tintenklecks/HomePad.git
cd HomePad
swift test -c release -j 5
bash mac/build.sh
open dist/HomePad.app
```

L’application est signée localement et non notariée. Pour l’installer, quittez HomePad et copiez l’application depuis `dist` dans Applications. Ne lancez qu’une copie à la fois.

## Connexion et langue

1. Cliquez sur la montagne dans la barre des menus. La langue initiale est l’anglais. Sélectionnez **Settings & Plugins… → HomePad → Language → Français**.
2. Ouvrez le [tableau de bord local](http://127.0.0.1:8787/). Vérifiez les autorisations dans **Accès**, puis activez le partage sur votre réseau privé. Le Mac doit rester allumé et connecté. HomePad utilise l’interface `en0` et un sous-réseau IPv4 privé /24.
3. Sur l’iPad connecté au même réseau, ouvrez dans Safari l’adresse indiquée par le Mac. Si le nom local échoue, essayez l’adresse IP avec le port 8787. Ajoutez la page à l’écran d’accueil.
4. Sélectionnez **Customize → Language → Français → Save** sur l’iPad. La langue des [réglages web du Mac](http://127.0.0.1:8788/) se choisit séparément en haut à droite.

## Utilisation

**Adapter** permet de choisir l’écran initial, le défilement et les widgets de cet appareil. Utilisez toujours la même adresse pour conserver vos réglages. Touchez la météo pour consulter sept jours de prévisions. Recherchez une ville ou un code postal dans **Lieu météo**. Les articles de SRF restent dans leur langue d’origine.

Dans **Photos**, balayez vers la gauche pour avancer et touchez l’image pour afficher les commandes. L’ouverture manuelle suspend le défilement des vues. Pour un cadre permanent, choisissez Photos comme écran initial et désactivez le défilement.

Les vues Développement et Système regroupent les assistants de code, Git, Xcode, Docker et les ressources du Mac. La vue Maison réunit les tâches, les événements, les données du domicile et les fichiers locaux. Les modules s’activent sur le Mac.

## Confidentialité

Tous les appareils du sous-réseau autorisé peuvent consulter les widgets actifs, les photos et les aperçus via HTTP sans authentification ni chiffrement. Gardez le partage sur un réseau de confiance et ne publiez aucun port sur Internet. Les aperçus des titres et objets de messages sont facultatifs. N’autorisez que des modules de confiance, car ils utilisent vos droits.

Pour Apple Home, créez un raccourci en lecture seule nommé `HomePad Status` qui renvoie une valeur sous forme de texte. Pour Home Assistant, utilisez une adresse HTTPS et un jeton longue durée enregistré dans le trousseau du Mac. Le [guide anglais](../README.md) détaille les sources, les limites et le dépannage.
