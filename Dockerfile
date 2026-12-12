# Image officielle Python imposée par le sujet
FROM python:3.13.0-alpine3.20

# Répertoire de travail dans le conteneur
WORKDIR /app

# Copie du script dans /app
COPY sum.py /app/sum.py

# Garde le conteneur actif après son démarrage (utile pour Jenkins : docker exec)
CMD ["tail", "-f", "/dev/null"]
