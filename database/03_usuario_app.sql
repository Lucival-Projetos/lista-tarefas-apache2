-- 03 - Usuário dedicado da aplicação (princípio do menor privilégio)
-- Esta é a versão MANUAL do que scripts/configurar_banco.sh executa.
-- A senha precisa atender à política escolhida no mysql_secure_installation
-- (STRONG: >= 8 caracteres, números, maiúsculas/minúsculas e especiais).
-- Troque __SENHA_APP__ antes de executar e NUNCA versione a senha real.
CREATE USER IF NOT EXISTS 'app_tarefas'@'localhost' IDENTIFIED BY '__SENHA_APP__';
GRANT SELECT, INSERT, UPDATE, DELETE ON lista_tarefas.* TO 'app_tarefas'@'localhost';
FLUSH PRIVILEGES;
