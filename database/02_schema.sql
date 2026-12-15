-- 02 - Estrutura das tabelas
-- Executar como root:  mysql -u root -p < database/02_schema.sql
-- (roteiro: USE <banco>;  e depois SELECT DATABASE(); para conferir)

-- Garante UTF-8 mesmo se o cliente mysql rodar com locale POSIX/C (evita "Concluída" gravado como "ConcluÃ­da").
SET NAMES utf8mb4;
USE lista_tarefas;

CREATE TABLE IF NOT EXISTS tarefas (
    id                INT UNSIGNED NOT NULL AUTO_INCREMENT,
    titulo            VARCHAR(150) NOT NULL,
    descricao         TEXT NULL,
    status            ENUM('Pendente', 'Concluída') NOT NULL DEFAULT 'Pendente',
    data_criacao      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_atualizacao  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_tarefas_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
