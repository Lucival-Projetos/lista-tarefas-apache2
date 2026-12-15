-- Verificações (comandos do roteiro: SHOW DATABASES, USE, SELECT DATABASE())
-- Executar como root:  mysql -u root -p < database/verificar.sql
SHOW DATABASES;
USE lista_tarefas;
SELECT DATABASE() AS banco_selecionado;
SHOW TABLES;
DESCRIBE tarefas;
SELECT COUNT(*) AS total_tarefas FROM tarefas;
SHOW GRANTS FOR 'app_tarefas'@'localhost';
SHOW VARIABLES WHERE Variable_name IN ('bind_address','mysqlx_bind_address','character_set_server');
