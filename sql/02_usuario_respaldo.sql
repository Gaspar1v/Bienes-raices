CREATE USER IF NOT EXISTS 'br_respaldo'@'localhost' IDENTIFIED BY 'CambiarEstaClaveRespaldo#2026';
GRANT SELECT, LOCK TABLES, SHOW VIEW ON bienes_raices.* TO 'br_respaldo'@'localhost';
FLUSH PRIVILEGES;
