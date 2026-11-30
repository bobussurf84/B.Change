# DZ Change - APK de test
1. Créez un dépôt GitHub PUBLIC (nécessaire pour raw.githubusercontent.com) et déposez tout ce dossier (branche main).
2. Onglet Actions > "Scrape rates" > Run workflow (remplit data/rates.json). Lisez les logs : ajustez scraper/scrape.py si une source est vide.
3. Le workflow "Build APK" se lance au push. Téléchargez l'artefact "dz-change-apk" > app-release.apk.
4. Installez sur Android (autoriser sources inconnues).
