FROM php:8.2-apache

# Installer l'extension MySQL et curl (pour le HEALTHCHECK)
RUN apt-get update && apt-get install -y curl \
    && rm -rf /var/lib/apt/lists/* \
    && docker-php-ext-install mysqli pdo pdo_mysql

# Changer le port d'écoute d'Apache vers 8080 (nécessaire pour le non-root)
RUN sed -i 's/Listen 80/Listen 8080/' /etc/apache2/ports.conf \
    && sed -i 's/:80>/:8080>/' /etc/apache2/sites-available/000-default.conf

# Créer un utilisateur non-root
RUN useradd --create-home appuser \
    && chown -R appuser:appuser /var/www/html /var/log/apache2 /var/run/apache2

# Copier le code applicatif
COPY . /var/www/html/

# Passer en utilisateur non-root
USER appuser

EXPOSE 8080

HEALTHCHECK --interval=10s --timeout=3s --retries=3 \
  CMD curl -f http://localhost:8080/health.php || exit 1

CMD ["apache2-foreground"]


