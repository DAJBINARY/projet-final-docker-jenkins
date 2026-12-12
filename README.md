# Projet final : Docker et Jenkins — ECE MSc M1 2026/2027

## Contenu

| Fichier | Rôle |
|---|---|
| `sum.py` | Script qui additionne deux nombres passés en arguments |
| `Dockerfile` | Image `python:3.13.0-alpine3.20`, copie `sum.py` dans `/app`, conteneur maintenu actif |
| `test_variables.txt` | Jeux de test : `arg1 arg2 somme_attendue` |
| `Jenkinsfile` | Pipeline Build → Run → Test → Deploy + post (nettoyage) |
| `rapport/Rapport_Projet_Final_DevOps_Diaby_Abdoul_Jalil.pdf` | Rapport du projet avec les captures d'écran |

> Remarque : dans le listing du sujet, `sys.exit(1)` n'est pas indenté sous `except ValueError`,
> ce qui ferait quitter le script à chaque exécution. Il est corrigé ici (placé dans le bloc `except`).

## Partie 1

### Question 1 — Dockerfile

```dockerfile
FROM python:3.13.0-alpine3.20
WORKDIR /app
COPY sum.py /app/sum.py
CMD ["tail", "-f", "/dev/null"]
```

`tail -f /dev/null` ne se termine jamais : le conteneur reste actif, ce qui permet à Jenkins
d'y lancer des commandes avec `docker exec`.

### Question 2 — Construction de l'image

```bash
docker build -t sum-python-app .
```

### Question 3 — Exécution du conteneur

```bash
docker run -it --rm sum-python-app python /app/sum.py 5 10
# 15.0
```

Les arguments placés après le nom de l'image remplacent le `CMD` : le script est exécuté
avec les deux nombres, puis le conteneur s'arrête (`--rm` le supprime).

## Partie 2 — Pipeline Jenkins

1. **Environnement** : `agent any`, variables `CONTAINER_ID`, `SUM_PY_PATH`, `DIR_PATH`, `TEST_FILE_PATH`.
2. **Build** : `docker build -t sum-python-app "%DIR_PATH%"`.
3. **Run** : `docker run -d sum-python-app` ; la dernière ligne de la sortie (l'ID) est stockée dans `CONTAINER_ID`.
4. **Test** : pour chaque ligne de `test_variables.txt`,
   `docker exec <CONTAINER_ID> python /app/sum.py <arg1> <arg2>`, puis comparaison avec la somme attendue
   (`echo` si réussi, `error` sinon).
5. **post / always** : `docker stop` puis `docker rm` du conteneur, quel que soit le résultat.
6. **Deploy** : `docker login`, `docker tag sum-python-app dajbinary/sum-python-app:latest`, `docker push`.
   Jenkins tourne sous l'utilisateur Windows : `docker login` réutilise la session DockerHub de Docker Desktop,
   aucun mot de passe n'est stocké dans Jenkins.

### Mise en place dans Jenkins (Windows)

1. Dépôt : https://github.com/DAJBINARY/projet-final-docker-jenkins
2. Lancer Jenkins (Java 17/21) : `java -DJENKINS_HOME=... -jar jenkins.war --httpPort=8081`, installer les plugins suggérés.
3. *New Item* → **Pipeline** → *Pipeline script from SCM* → Git → URL du dépôt → Script Path `Jenkinsfile`.
4. *Build Now*. Docker Desktop doit tourner et être accessible par l'utilisateur qui exécute Jenkins.

Les chemins sont relatifs au workspace Jenkins (`${WORKSPACE}`). Pour utiliser des chemins locaux
fixes, remplacer par exemple `DIR_PATH = "C:\\Users\\...\\projet-final-docker-jenkins"`.

## Vérification locale (effectuée)

```
5 + 10 = 15.0         (attendu 15)   OK
3.5 + 7.2 = 10.7      (attendu 10.7) OK
-2 + 4 = 2.0          (attendu 2)    OK
0 + 0 = 0.0           (attendu 0)    OK
-3 + -7 = -10.0       (attendu -10)  OK
1.1 + 2.2 = 3.3000000000000003 (attendu 3.3) OK (comparaison en float)
```
