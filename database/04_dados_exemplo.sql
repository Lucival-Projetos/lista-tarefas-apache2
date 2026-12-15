-- 04 - Dados de exemplo (opcional). Só insere se a tabela estiver vazia.

-- Garante UTF-8 mesmo se o cliente mysql rodar com locale POSIX/C (evita "Concluída" gravado como "ConcluÃ­da").
SET NAMES utf8mb4;
USE lista_tarefas;

INSERT INTO tarefas (titulo, descricao, status)
SELECT * FROM (
    SELECT 'Instalar o MySQL 8.4 LTS'       AS titulo, 'Repositório oficial + mysql_secure_installation.'   AS descricao, 'Concluída' AS status
    UNION ALL
    SELECT 'Configurar Apache (vhost + proxy reverso)', 'Frontend na porta 80, backend PHP em 127.0.0.1:8080.', 'Concluída'
    UNION ALL
    SELECT 'Configurar zona no BIND9',        'Registro A para o nome do site apontando para a VM.',          'Pendente'
    UNION ALL
    SELECT 'Estudar PHP + MySQL',             'Revisar conexão com mysqli e operações CRUD.',                 'Pendente'
) AS exemplo
WHERE NOT EXISTS (SELECT 1 FROM tarefas);
