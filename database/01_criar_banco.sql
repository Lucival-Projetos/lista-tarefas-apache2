-- 01 - Criar o banco de dados (roteiro: CREATE DATABASE)
-- Executar como root:  mysql -u root -p < database/01_criar_banco.sql

-- Garante UTF-8 mesmo se o cliente mysql rodar com locale POSIX/C (evita "Concluída" gravado como "ConcluÃ­da").
SET NAMES utf8mb4;
CREATE DATABASE IF NOT EXISTS lista_tarefas
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
