#!/usr/bin/env bash
# Cria banco, tabelas, usuário da aplicação e o arquivo de configuração do PHP.
# Pré-requisito: MySQL instalado e protegido (fases 2 a 4 do roteiro).
#
# Uso:   sudo ./scripts/configurar_banco.sh
# Opções por variável de ambiente:
#   DB_NAME (lista_tarefas)  DB_USER (app_tarefas)  DB_APP_PASS (gerada se vazia)
#   CARREGAR_DADOS=0  -> não insere os dados de exemplo
#   CONFIG_DIR (/etc/lista-tarefas)  WEB_GROUP (www-data)
set -euo pipefail

BANCO="${DB_NAME:-lista_tarefas}"
USUARIO_APP="${DB_USER:-app_tarefas}"
CARREGAR_DADOS="${CARREGAR_DADOS:-1}"
CONFIG_DIR="${CONFIG_DIR:-/etc/lista-tarefas}"
WEB_GROUP="${WEB_GROUP:-www-data}"
CONFIG_FILE="$CONFIG_DIR/config.php"
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SQL_DIR="$RAIZ/database"

die() { echo "ERRO: $*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "execute com sudo."
command -v mysql >/dev/null || die "cliente mysql não encontrado (veja a fase de instalação do roteiro)."
[[ $BANCO =~ ^[A-Za-z0-9_]+$ && $USUARIO_APP =~ ^[A-Za-z0-9_]+$ ]] || die "DB_NAME/DB_USER aceitam apenas letras, números e _."

# Arquivo de opções temporário: evita senha na linha de comando e no histórico.
escrever_opt() { # $1=arquivo $2=usuario $3=senha
    local s="${3//\\/\\\\}"; s="${s//\"/\\\"}"
    printf '[client]\nuser=%s\npassword="%s"\ndefault-character-set=utf8mb4\n' "$2" "$s" > "$1"
}
OPT_ROOT="$(mktemp)"; OPT_APP="$(mktemp)"
trap 'rm -f "$OPT_ROOT" "$OPT_APP"' EXIT
chmod 600 "$OPT_ROOT" "$OPT_APP"

read -rsp "Senha do usuário root do MySQL: " ROOT_PASS; echo
escrever_opt "$OPT_ROOT" root "$ROOT_PASS"
MYSQL_ROOT=(mysql --defaults-extra-file="$OPT_ROOT")
"${MYSQL_ROOT[@]}" -e "SELECT 1" >/dev/null 2>&1 || die "não foi possível autenticar como root."

gerar_senha() {
    local s
    while true; do
        s="$(LC_ALL=C tr -dc 'A-Za-z0-9@#%^*_-' </dev/urandom | head -c 24 || true)"
        if [[ $s =~ [a-z] && $s =~ [A-Z] && $s =~ [0-9] && $s =~ [@#%^*_-] ]]; then
            printf '%s' "$s"; return
        fi
    done
}

if [[ -n "${DB_APP_PASS:-}" ]]; then
    APP_PASS="$DB_APP_PASS"
    [[ $APP_PASS != *\'* && $APP_PASS != *\\* ]] || die "a senha não pode conter ' nem \\."
else
    APP_PASS="$(gerar_senha)"
fi

echo "==> 1/5 Criando banco ($BANCO)"
"${MYSQL_ROOT[@]}" < "$SQL_DIR/01_criar_banco.sql"

echo "==> 2/5 Criando tabelas"
"${MYSQL_ROOT[@]}" < "$SQL_DIR/02_schema.sql"

echo "==> 3/5 Criando usuário da aplicação ($USUARIO_APP@localhost)"
"${MYSQL_ROOT[@]}" <<SQL
CREATE USER IF NOT EXISTS '${USUARIO_APP}'@'localhost' IDENTIFIED BY '${APP_PASS}';
ALTER USER '${USUARIO_APP}'@'localhost' IDENTIFIED BY '${APP_PASS}';
GRANT SELECT, INSERT, UPDATE, DELETE ON \`${BANCO}\`.* TO '${USUARIO_APP}'@'localhost';
FLUSH PRIVILEGES;
SQL

if [[ $CARREGAR_DADOS == 1 ]]; then
    echo "==> 4/5 Inserindo dados de exemplo (apenas se a tabela estiver vazia)"
    "${MYSQL_ROOT[@]}" < "$SQL_DIR/04_dados_exemplo.sql"
else
    echo "==> 4/5 Dados de exemplo ignorados"
fi

echo "==> 5/5 Gravando $CONFIG_FILE"
install -d -m 750 -o root -g "$WEB_GROUP" "$CONFIG_DIR" 2>/dev/null \
    || { install -d -m 750 "$CONFIG_DIR"; echo "AVISO: grupo '$WEB_GROUP' não existe; ajuste o grupo de $CONFIG_DIR depois de instalar o Apache."; }
( umask 077; cat > "$CONFIG_FILE" <<PHP
<?php
// Gerado por scripts/configurar_banco.sh em $(date '+%F %T'). Não versionar.
return [
    'host'    => 'localhost',
    'usuario' => '${USUARIO_APP}',
    'senha'   => '${APP_PASS}',
    'banco'   => '${BANCO}',
];
PHP
)
chown root:"$WEB_GROUP" "$CONFIG_FILE" 2>/dev/null || true
chmod 640 "$CONFIG_FILE"

escrever_opt "$OPT_APP" "$USUARIO_APP" "$APP_PASS"
TOTAL="$(mysql --defaults-extra-file="$OPT_APP" -N -e "SELECT COUNT(*) FROM \`${BANCO}\`.tarefas")" \
    || die "o usuário da aplicação não conseguiu ler a tabela."
echo "OK: $USUARIO_APP acessa $BANCO ($TOTAL tarefa(s))."
echo "Credenciais gravadas em $CONFIG_FILE (root:$WEB_GROUP, modo 640). Reexecutar o script gira a senha."
